# Axis

App modular para iPhone (iOS 17+) pensada para reunir herramientas del día a día en un solo lugar, sin gastar el límite de App IDs en SideStore / AltStore, sin anuncios y sin suscripciones.

## Módulos disponibles

### Notas
Control académico diseñado para materias universitarias sin enredos:
* **Materias teóricas y con laboratorio:** Separa Teoría y Laboratorio de forma independiente hasta la definitiva final, con porcentajes configurables por corte y por tipo de evaluación.
* **Acumulado progresivo:** Muestra lo que llevas sumado en la materia a medida que agregas notas, sin ceros inventados.
* **Predicciones por corte:** En los cortes 1 y 2 calcula cuánto necesitas en lo pendiente para pasar el corte; en el corte 3 te dice cuánto debes sacar en el parcial para pasar la materia con `3.0`.
* **Entrada rápida y personalización:** Acepta formatos como `4`, `35`, `4.00` o `400`, permite asignar un color por materia y borrar notas o materias deslizando (con doble confirmación).

## Instalación

1. Ve a [**Releases**](../../releases/latest) y descarga el archivo `.ipa` más reciente.
2. Ábrelo e instálalo desde **SideStore** o **AltStore** en tu iPhone (requiere iOS 17.0 o superior).

## Cómo está organizado el proyecto

```text
├── .github/workflows/   # Compilación automática del .ipa en la nube (XcodeGen + xcodebuild)
├── Sources/
│   ├── Core/            # Persistencia con SwiftData, registro de módulos y utilidades
│   ├── Hub/             # Pantalla principal con acceso a cada miniapp
│   └── Modules/         # Módulos independientes (actualmente: Notas)
└── project.yml          # Definición del proyecto para XcodeGen
