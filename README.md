# Evoru

**Evoru** (`com.starcksplay.evoru`) es una aplicación de notas manuscritas de código abierto para Android pensada para tablets con lápiz óptico (stylus), construida como un fork independiente y personalizado de [Saber](https://github.com/saber-notes/saber).

> **English summary:** Evoru is an independent, open-source handwritten note-taking app for Android stylus tablets derived from [Saber](https://github.com/saber-notes/saber) under the **GNU GPLv3** license. It preserves full `.sbn2` notebook compatibility while adding geometric scratch-to-erase, fast vector shape rendering, editable shapes, atomic saves, a safe trash bin, Google Drive sync, and tablet performance optimizations.

---

## Características principales

### Escritura, dibujo y borrado
- **Tachado automático geométrico (`GestureEraser`):** Borrá trazos o formas tachándolos con un garabato rápido al levantar el lápiz (solo en `Pen` normal, nunca en resaltador ni herramienta de formas).
  - Usa intersección física real segmento-a-segmento, veto anti-rulos (`o`, `O`, `0`, `g`, `a`, `e`, `8`, `ס`, `ם`, `os`), proyección en 6 ángulos con histéresis y 3 niveles de sensibilidad (**Sensible / Normal / Estricto**).
  - Borrado quirúrgico (solo elimina lo realmente cruzado) con **1 solo Deshacer atómico y reversible**.
- **Goma en 2 modos:** Borrado por trazo completo y borrado preciso por segmento.
- **Formas vectoriales rápidas y editables:**
  - Herramienta de formas (`ShapePen`: línea, flecha, rectángulo, círculo, triángulo, rombo) con renderizado vectorial liviano directo en `Canvas` (sin `perfect_freehand` en polilíneas), manteniendo carga fluida incluso en cuadernos con decenas de formas.
  - Formas editables (`EditableShape`) con *hold-to-snap* (`shape_ai`), manijas de ajuste, imantado a vértices/bordes y selección con lazo.
- **Patrones de fondo personalizables** y modo oscuro con inversión automática de tinta, imágenes y PDFs.

### Organización, respaldo y seguridad de datos
- **100% compatible con `.sbn2`:** Mantiene compatibilidad total con cuadernos en formato `.sbn2` de Saber.
- **Guardado atómico con recuperación `.bak`:** Evita corrupción de notas ante cierres inesperados.
- **Papelera segura:** Permite recuperar notas eliminadas antes del borrado definitivo.
- **Sincronización con Google Drive:** Respaldo opcional en tu propia cuenta de Google Drive, botón *Sincronizar ahora* y soporte de mover/renombrar sin duplicados.
- **Exportación a PDF vectorial** y compartido rápido (incluyendo Telegram).

### Rendimiento e idiomas
- **Optimizado para tablets Android de gama media (4 GB RAM, ej. Lenovo Tab M11):** Deserialización en `Isolate` en segundo plano, caché liviana de bounding boxes (`fastBounds`), liberación de cachés derivadas en páginas fuera de pantalla, recordar última página y opción de abrir el último cuaderno al iniciar.
- **Interfaz multilingüe completa (28 idiomas):** todas las funciones y ajustes de Evoru traducidos a los 28 idiomas soportados por la app.

---

## Descarga (Android ARM64)

Descargá el último APK desde la sección de **[Releases](https://github.com/Starcksplay/Evoru/releases/latest)**.

---

## Compilar desde el código fuente

### Requisitos
- Flutter SDK (`>= 3.50.0`, Dart `^3.14.0`)
- Android SDK + JDK 17

### Compilar APK Release (ARM64)
```bash
flutter pub get
flutter build apk --release --target-platform android-arm64 --dart-define=UPDATE_CHECK=false
```

El APK generado se guarda en:
```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## Licencia, atribución y aviso legal

- **Licencia:** Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0 (GPLv3)**. Consultá el texto completo en [LICENSE.md](LICENSE.md).
- **Proyecto original (Upstream):** Evoru es un trabajo derivado basado en **[Saber](https://github.com/saber-notes/saber)**, creado por **Adil Hanney** y sus colaboradores, licenciado originalmente bajo GNU GPLv3.
- **No afiliación:** Evoru (`com.starcksplay.evoru`) es un fork **independiente y no oficial**. No está afiliado, patrocinado ni respaldado por Saber ni por Adil Hanney.
- **Registro de modificaciones y avisos de terceros:** Consultá [NOTICE.md](NOTICE.md) para el detalle de autoría, modificaciones realizadas conforme a la Sección 5(a) de la GPLv3 y dependencias de terceros.
- **Política de privacidad:** Consultá [privacy_policy.md](privacy_policy.md).
- **Exención de garantía:** Este software se proporciona **"TAL CUAL" ("AS IS")**, sin garantía de ningún tipo, expresa o implícita, conforme a las Secciones 15 y 16 de la licencia GNU GPLv3.
