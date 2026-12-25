# 93.7

Exploración en primera persona. El dial de la radio decide qué versión del motel existe.
Godot 4.7.2, exportación web sin hilos. Node solo para el servidor local.

- `JUGAR.bat`: abre la versión exportada en http://localhost:8937
- `EDITAR.bat`: abre el proyecto en Godot (la canción no suena desde el editor)
- `PROBAR.bat`: recorre el juego completo, con los dos finales
- `EXPORTAR.bat`: regenera `build/` después de un cambio

Teclas: WASD y mouse; rueda o Q/E para el dial.

La música sale del reproductor de YouTube integrado: `head.html` es la fuente, pero lo que se
exporta es la copia en `html/head_include` de `export_presets.cfg`. Hay que cambiar las dos.
Si se mueve Godot, corregir la ruta `GODOT` en los tres .bat.
