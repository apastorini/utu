# Clase 09 — Seguridad en los respaldos

## Objetivo
Los respaldos son la **copia de todo lo valioso de la organización**, concentrada en una sola infraestructura. Esta clase cubre cómo protegerlos (ransomware, 3-2-1, inmutabilidad), y las dos arquitecturas de conectividad típicas del caso de ejemplo: el **media server intermedio** y el **staging sin agente** — con el detalle de flujos que exige cada uno.

---

## 1. Por qué los respaldos son un objetivo de primer nivel

### La lógica del atacante (ransomware)
Un ransomware no "gana" cifrando los servidores: gana cifrando **también las copias**. Si las copias mueren con los datos, la organización **tiene que pagar**. Por eso los ataques modernos tienen pasos explícitos:
1. Comprometer una máquina con poca protección (testing, un notebook...).
2. Moverse lateralmente hacia la infra de respaldos (si hay caminos).
3. Buscar las credenciales del sistema de respaldos (frecuentemente reutilizadas).
4. **Borrar o cifrar los respaldos** y después, recién, los datos.

Consecuencia: la pregunta de seguridad clave no es "¿respaldamos?", sino **"¿puede un compromiso del ambiente productivo (o del propio sistema de respaldos) destruir todas las copias?"**

### El patrón 3-2-1 (y sus variantes)
| Regla | Significado |
|-------|-------------|
| **3** copias de los datos | Producción + al menos 2 respaldos |
| **2** medios distintos | No todo en el mismo storage/datastore |
| **1** copia **fuera** (offline/inmutable) | Al menos una copia que el atacante no pueda tocar por red |

Variantes modernas (3-2-1-1-0): agregar **1 copia inmutable** y **0 errores verificados** (pruebas).

### Inmutabilidad
**Almacenamiento inmutable**: el storage garantiza que durante un período (por ejemplo, 30 días) **nadie** —ni el administrador— puede borrar o modificar las copias. Es el antídoto directo contra "el atacante borró los respaldos". NetBackup soporta esto en MSDP (WORM/immutable) y es uno de los elementos de la solución "Isolated Recovery Environment" (IRE) de Veritas: zona aislada de recuperación + inmutabilidad + verificación de copias.

> Ojo con lo visto en tu conversación: el IRE resuelve la protección **de las copias**, no los problemas de quiesce/cadena/consistencia. Es complemento, no sustituto.

---

## 2. Arquitectura 1: agente en producción + media server intermedio

### El diseño
```
[Prod: VM SQL con agente] ──(flujo de datos)──> [Media server: zona intermedia] ──> [Storage de respaldos]
        ^                                                |
        └────── (control de jobs / metadata) ────────────┘
```

### Los flujos que hay que documentar (matriz)
Para la versión exacta de NetBackup en uso, los flujos típicos incluyen (números varían por versión — **por eso se pide la matriz del fabricante**):

| Flujo | Quién inicia | Para qué |
|-------|--------------|----------|
| Cliente → Media server | Cliente | Enviar datos de respaldo |
| Primary ↔ Cliente | Ambos sentidos según función | Lanzar jobs, metadata, listas de archivos |
| Primary ↔ Media server | Primary | Coordinación |
| Cliente → Primary (daemons) | Varía | Registro de estado |

### Las condiciones de seguridad para aprobar este diseño
1. **Matriz de flujos documentada por el fabricante** para esa versión — no aceptar "creo que solo inicia el cliente".
2. **Reglas de firewall por flujo**: origen/destino/puerto específico. Nada de "todo entre esas dos zonas".
3. **El media server no es puente**: desde la zona de respaldos **no** se puede iniciar conexión hacia ninguna otra zona (probarlo con pruebas negativas).
4. **Credenciales segregadas**: el agente usa una cuenta dedicada, con el mínimo privilegio necesario (ojo: para T-SQL Snapshots esa cuenta necesita *sysadmin* en SQL — riesgo que hay que aceptar formalmente y compensar con hardening).
5. **Sin credenciales compartidas** entre la zona de respaldos y producción (los atacantes reutilizan cuentas).
6. **Hardening del media server**: es una máquina que "habla con producción"; mínima superficie, parches al día, sin acceso administrativo compartido.

### Ventaja / costo
✅ Respaldos "inteligentes" (agente habla el idioma de la base, logs, AG). ❌ Requiere conectividad bidireccional controlada y una cuenta privilegiada en producción.

---

## 3. Arquitectura 2: sin agente + staging con push (la de mínima conectividad)

### El diseño
```
[SQL Server prod] --genera dumps localmente--> [disco local] 
        |
        └──(transferencia iniciada DESDE prod)──> [Zona staging] --> [NetBackup lee archivos] --> [Storage]
```

1. SQL Server genera sus dumps/log backups **localmente** (jobs nativos, mecanismo propio del motor).
2. Un proceso **iniciado desde producción** copia esos archivos a la zona de staging (por ejemplo, `robocopy` programado, o un agente de transferencia ligero).
3. NetBackup respalda la carpeta de staging como **archivos** (política Standard), sin entrar nunca a producción.
4. El staging tiene **cuota/rotación**: conserva lo necesario hasta que NetBackup lo respaldó.

> **Rotación de archivos** = el ciclo "guardar lo nuevo, borrar lo viejo" (ej.: conservar los últimos 5 dumps; al crearse uno nuevo, borrar el más viejo). El cuidado crítico: la regla debe ser **"borrar solo lo que ya está confirmado en el catálogo de NetBackup"** (o con antigüedad suficiente). Si la rotación borra un dump antes de que NetBackup lo procese, ese respaldo **nunca existió** — y nadie se entera hasta intentar restaurar.

### Las condiciones de seguridad
1. **Un solo sentido**: producción → staging. Nada inicia desde staging hacia producción (probar).
2. **Integridad de la transferencia**: checksum/hash de cada archivo; alertar si falta o difiere.
3. **Timing**: la copia a staging debe completarse **antes** de que NetBackup respalde, y el staging no debe borrar lo que todavía no fue respaldado (coordinar la rotación con el éxito de los jobs).
4. **La consistencia la garantiza el motor** (los dumps son application-consistent por diseño) — no hay quiesce ni VSS involucrados. Ventaja estructural enorme.
5. **La máquina que hace la transferencia** (si es aparte) es de producción, minimal, con credencial dedicada de solo-escritura a staging.

### Ventaja / costo
✅ Conectividad mínima y en el sentido más seguro; sin agente pesado; consistencia garantizada por el motor. ❌ No respalda la **VM** (se necesita un respaldo de VM aparte, sin quiesce, para SO/binarios), y el point-in-time depende de la frecuencia de los dumps/logs.

---

## 4. ¿Y el respaldo de la VM en este cuadro?

En ambas arquitecturas, el backup de la VM (por hipervisor) requiere que la infra de respaldos hable con **vCenter/ESXi**. Opciones para no romper segmentación:
- Aislar esa comunicación en la zona de respaldos con reglas mínimas (vCenter API + puertos de transporte).
- O **excluir los discos de la base** del respaldo de VM (respaldar solo SO/binarios, sin quiesce) y dejar la base 100% a dumps nativos. El "respaldo de VM" queda liviano, rápido y sin tocar la base — y la conectividad al hipervisor es la única excepción documentada.

🏦 **En tu contexto:** esta segunda opción (VM sin quiesce para SO/binarios + base por dumps nativos a staging) es probablemente la que mejor cumple tu restricción: mínima conectividad, sin VSS, sin mezcla de cadenas, y el punto crítico a negociar es solo el acceso a vCenter desde la zona de respaldos.

---

## 5. Más controles de seguridad transversales

| Control | Qué evita |
|---------|-----------|
| **Cuentas dedicadas + rotación de credenciales** | Reutilización de claves comprometidas |
| **MFA/acceso administrativo restringido a la consola de respaldos** | Que un compromiso de un escritorio admin destruya copias |
| **Segregación de roles**: quien administra respaldos ≠ quien administra producción | Un solo compromiso no alcanza para todo |
| **Alertas por operaciones destructivas** (borrar imágenes, expirar, cambiar retención) | Sabotaje interno o externo detectado a tiempo |
| **Verificación de integridad de imágenes** (catalog check, forced rescan periódico) | Copias corruptas silenciosas |
| **Air gap lógico**: la zona de respaldos no accede a producción | Movimiento lateral inverso |

---

## Resumen de la clase

1. Los respaldos son el objetivo real del ransomware: la pregunta clave es **¿puede un compromiso destruir todas las copias?**
2. **3-2-1 (+ inmutabilidad)** y las **pruebas** son el estándar mínimo; el IRE complementa.
3. **Media server intermedio**: viable con matriz de flujos documentada, reglas por flujo, cuenta dedicada y pruebas de que no es puente.
4. **Staging con push desde producción**: mínima conectividad, consistencia garantizada por el motor; requiere coordinar transferencia y rotación.
5. El respaldo de VM se puede limitar a SO/binarios sin quiesce, dejando la base a dumps nativos: la combinación que menos segmentación exige.

## Preguntas de auto-evaluación
1. ¿Por qué una copia inmutable cambia la ecuación de un ransomware?
2. ¿Cuál es el flujo "peligroso" del diseño con media server intermedio y cómo se controla?
3. En el staging, ¿quién garantiza la consistencia de la copia y por qué eso elimina el problema del quiesce?

🏦 **En tu contexto:** tu posición de RSI se puede formular así: *"Acompaño la evaluación técnica; la segmentación es requisito de diseño, no negociable. Antes de aprobar cualquier opción: matriz de flujos de la versión de NetBackup, reglas por flujo, pruebas negativas entre zonas, cuenta dedicada con mínimo privilegio aceptado formalmente, y plan de inmutabilidad de al menos una copia. Priorizo el diseño con mínima conectividad (staging + VM sin quiesce) y, si se necesita agente, media server segregado demostrando aislamiento efectivo."*
