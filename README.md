# SleepCrash

Juego de fiesta para iOS (y más adelante Android) hecho con Godot 4.8: todos contra todos a almohadazos, por rondas, hasta que solo queda uno despierto.

## Descargar el IPA

Cada cambio en `main` compila el juego en GitHub Actions y deja el IPA en la release **ultima**:

https://github.com/iOSbalance97/SleepCrash/releases/download/ultima/SleepCrash.ipa

Se instala con SideStore o LiveContainer (el IPA va sin firmar).

## Controles

| Acción | Táctil | Mando (DualSense) | Teclado |
|---|---|---|---|
| Moverse | Joystick (mitad izquierda) | Stick izquierdo | WASD |
| Mirar | Deslizar en la mitad derecha | Stick derecho | J L I K |
| Atacar · ¡Despierta! (Grogui) · Roncar (Sonámbulo) | ATACAR | R2 / R1 | F |
| Saltar | SALTAR | Cruz | Espacio |
| Voltereta | ESQUIVAR | Círculo | Mayús |
| Fijar rival | FIJAR | L2 / L1 | Q |
| Centrar cámara | — | Pulsar stick derecho | C |

## Estado

- [x] Fase 1: proyecto y compilación del IPA en GitHub Actions
- [x] Fase 2: muñeco en tercera persona, cámara, controles táctiles y mando
- [x] Calidad: estilo de dibujo animado con contornos, 6 personajes, 8 armas, 8 objetos, La Casa con 5 habitaciones y pantalla de inicio
- [x] Fase 3: barra de sueño, Grogui, Dormido (muñeco de trapo y saco) y Sonámbulos (ronquido y objetos lanzados)
- [x] Casa ampliada (x1,35), brazos con codo, almohadazo con carga y latigazo, andar encorvado con brazos colgando
- [ ] Fase 4: partida de 10 con bots, rondas y apagón

## Estructura

- `scenes/inicio.tscn`: pantalla de inicio (principal, personajes, galería y opciones).
- `scenes/partida.tscn`: modo práctica en La Casa.
- `scripts/personaje.gd`: el muñeco en pijama (movimiento, almohadazo, voltereta, animación).
- `scripts/modelado/constructor.gd`: crea mallas suaves (tornos, cápsulas, cajas redondeadas...) con color y patrón por vértice.
- `scripts/modelado/modelos_personajes.gd`: los 6 personajes.
- `scripts/modelado/modelos_objetos.gd`: armas, objetos y decorados.
- `scripts/escenarios/casa.gd`: La Casa (paredes, puertas, ventanas, muebles, luces y colisiones).
- `shaders/toon.gdshader` y `shaders/contorno.gdshader`: estilo de dibujo animado.
- `scripts/ui/`: menús y tema visual. `scripts/ajustes.gd`: ajustes guardados.
- `fuentes/`: Archivo Black y Montserrat (licencia OFL).
- `.github/workflows/ipa.yml`: compilación del IPA.
