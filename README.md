# Gym Health Tracker

App para iPhone (SwiftUI, iOS 17+) para seguir la rutina de ejercicios del día, tildar las series que vas haciendo y guardar el entrenamiento en la app **Salud**.

## Qué hace

Diseño **Liquid Glass**: tarjetas y hojas de vidrio esmerilado sobre un fondo de color, y una barra de pestañas flotante (Rutinas, Historial, Ajustes). En iOS 26 los controles usan el Liquid Glass nativo del sistema; en iOS 17 y 18 se ven con el mismo vidrio esmerilado.

- **Mis rutinas**: la rutina que toca hoy y todas tus rutinas. El modo se elige en Ajustes:
  - *Días fijos*: cada rutina tiene sus días y la app te muestra la de hoy.
  - *En orden*: te toca la que sigue a la última que hiciste, sin importar el día. Podés saltearla ("Prefiero hacer la siguiente").
- **Editor de rutinas**: nombre, días y ejercicios de una biblioteca filtrable por grupo muscular. Tocando un ejercicio cambiás sus series, repeticiones, peso y su lugar en la rutina; los números se pueden escribir con el teclado o ajustar con − y +. El botón ▶ de cada ejercicio (en la lista y al agregar) abre una vista previa con la animación y el consejo.
- **Buscador** en "Elegí ejercicios", combinable con el filtro por grupo muscular.
- **Animaciones dibujadas** para:
  - *Pecho*: Press de pecho en máquina, Apertura en máquina.
  - *Hombros*: Press de hombros en máquina, Vuelos laterales en máquina.
  - *Espalda*: Jalón al pecho, Remo sentado en dorsalera.
  - *Brazos*: Curl de bíceps con barra, Curl de bíceps alternado con mancuernas, Tríceps en polea con barra y con soga.
  - *Piernas*: Prensa 45°, Extensión de cuádriceps en sillón, Curl femoral sentado en sillón, Sentadilla hack en máquina.
- **Ejercicio actual**: un ejercicio por pantalla con una figura animada (se puede pausar), el consejo y una tabla de series donde anotás peso y repeticiones y las vas tildando. Si tocás Completado sin tildar todas, pregunta cuántas hiciste.
- **¿Cuántas repeticiones más te salían?**: al terminar la última serie la app pregunta y ajusta el peso (o las repeticiones) para la próxima vez.
- **Terminar antes**: podés cortar el entrenamiento, ver el resumen y guardar lo que hiciste.
- **Rutina completa**: calorías activas estimadas, minutos, pulso promedio, los ajustes para la próxima y **Guardar en Salud**.
- **Historial**: entrenamientos y minutos de la semana, progreso de tus ejercicios principales y la lista de entrenamientos.
- **Ajustes**: modo de la rutina, orden de la rotación, guardar o no en Salud, cuánto sube el peso, la **apariencia** y el **fondo**.

### Apariencia y fondos

En Ajustes › Apariencia elegís **Claro**, **Oscuro** o **Sistema** (sigue el modo del iPhone, también cuando cambia solo de noche).

En Ajustes › Fondo podés elegir uno de los fondos que vienen con la app (Discos, Atardecer, Menta, Aurora, Lavanda y Neutro) o usar una foto tuya. Cada fondo tiene una versión clara y una oscura que acompaña a la apariencia. La foto se muestra desenfocada y con un velo claro u oscuro para que el texto se siga leyendo.

Lo que se guarda en Salud: un entrenamiento de *Fuerza tradicional* con su duración, las calorías activas y los pulsos que haya medido la app.

## Ritmo cardíaco sin Apple Watch

Hay tres formas, todas incluidas en la app (tocá el indicador de pulso en la pantalla del ejercicio):

1. **Banda de pecho o sensor Bluetooth** (la más precisa, pulso en vivo): cualquier sensor con el perfil Bluetooth estándar de ritmo cardíaco, por ejemplo Polar H9/H10, Garmin HRM, Wahoo TICKR, Coospo o Magene. Las bandas cuestan entre 25 y 90 USD. Muchos relojes (Garmin, Polar, Coros, Amazfit) también pueden "transmitir pulso" por Bluetooth.
2. **Cámara del iPhone**: tapás la cámara trasera y el flash con la yema del dedo y en 20 segundos mide el pulso por el cambio de color de la piel (fotopletismografía). Sirve para medir en reposo, entre series; no durante el movimiento, y es menos precisa que una banda.
3. **Otro reloj o pulsera que sincronice con Salud** (Fitbit, Garmin, Xiaomi, Samsung, Amazfit, Withings…): si su app escribe el pulso en Salud, Gym Health lo lee solo y lo usa para el promedio.

## Instalar la IPA

Cada push a `main` (o un tag `v*`, o una ejecución manual) dispara la acción **Compilar IPA y publicar release**, que crea un release con el archivo `.ipa`.

La IPA no está firmada con un certificado de Apple (eso requiere una cuenta de desarrollador paga), así que hay que firmarla con tu Apple ID al instalarla:

- **Sideloadly** (Windows o Mac): conectá el iPhone, arrastrá la `.ipa`, poné tu Apple ID y dale *Start*.
- **AltStore**: abrí la `.ipa` desde AltStore en el iPhone.

Con un Apple ID gratuito la app dura 7 días y hay que volver a firmarla (AltStore lo hace solo). En el iPhone tenés que activar el *Modo desarrollador* (Ajustes › Privacidad y seguridad) y confiar en el perfil (Ajustes › General › VPN y gestión de dispositivos).

### Salud (HealthKit) y la firma

La IPA pide el permiso de HealthKit, pero **AltStore y Sideloadly con un Apple ID gratuito normalmente lo descartan** al volver a firmar: no le piden a Apple que lo habilite para la app. Todo lo demás funciona, pero Salud no se conecta, el pedido de permiso no aparece y Gym Health no figura en Salud › tu perfil › Apps.

Para que Salud funcione, la app tiene que estar firmada con un perfil que incluya HealthKit:

- **Cuenta paga de Apple Developer**: un App ID propio con la capacidad HealthKit y su perfil de aprovisionamiento.
- **Xcode en una Mac** (ver abajo): la firma automática habilita HealthKit para la app. Con un Apple ID gratuito debería alcanzar, pero no está probado en este proyecto.

## Compilar en tu Mac

```bash
brew install xcodegen
xcodegen generate
open GymHealthTracker.xcodeproj
```

En Xcode elegí tu equipo en *Signing & Capabilities* y ejecutá en tu iPhone. Salud no funciona en el simulador para todo (no hay sensores), pero la app corre igual.

## Estructura

```
GymHealthTracker/
  App/        punto de entrada
  Models/     rutinas, ejercicios, sesión de entrenamiento y almacenamiento local
  Services/   HealthKit, sensor Bluetooth de pulso, medición con la cámara
  Views/      pantallas (inicio, historial, ajustes, editor, ejercicio, pulso)
  Theme/      colores, tipografías (Barlow), vidrio y fondos
  Resources/  íconos y fuentes
project.yml   definición del proyecto para XcodeGen
```

Las fuentes Barlow y Barlow Condensed se distribuyen bajo la SIL Open Font License (`GymHealthTracker/Resources/Fonts/OFL.txt`).
