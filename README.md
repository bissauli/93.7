# A whisper and a sigh

A short game about letting someone go without ceasing to love them. The whole story is in `HISTORIA.md`.
One gesture, holding and letting go, in four stanzas. It lasts about five minutes.

The title offers two ways in: **Story**, and **Explore**, a tiny planet with no story and no hurry. Its ground curves under your feet, and walking straight in any direction brings you back to where you started. The river circles it; a bridge crosses it. There are six places, each with the air of a different record sleeve, butterflies, watercolour fish that swim through the air, a day that turns into night, and 35 things to photograph. Holding raises the camera, letting go takes the picture.

Made in Godot 4.7.2, with export presets for Windows and for the web without threads.

- `EDITAR.bat`: opens the project in Godot
- `PROBAR.bat`: without a window, walks around the planet and takes the 35 photos, then plays the story straight through and again chapter by chapter, and says if anything fails
- `EXPORTAR.bat`: builds the web version and the Windows `.exe`, and copies `A whisper and a sigh.exe` to the desktop
- `JUGAR.bat`: serves the exported web version at http://localhost:8937 (needs Node, and `EXPORTAR.bat` run first)

The start of each stanza is a checkpoint, saved with the options, the keys and the memories already lived in `user://a_whisper_and_a_sigh.cfg`. Photos go to `user://photos`; the album has a button that opens the folder.

Code:

- `juego.tscn`, `luna/juego.gd`: the story, step by step. `luna/pantalla.gd`: title, verses, voices and marks. `luna/menu.gd`: main menu, pause, options, keybinding and the save file. `luna/cuaderno.gd`: the memory gallery. `luna/piezas.gd`: the paper pieces both are drawn with. `luna/recuerdos.gd`: the ten paintings.
- `luna/mundo.gd`, `luna/arbol.gd`, `luna/cama.gd`: the places. `luna/louise.gd`: pose, gestures and crying. `luna/sonido.gd`: generated sound.
- `explorar.tscn`, `luna/explorar.gd`: Explore: walking, the hour, holding and letting go. `luna/valle.gd`: the map. All its sums happen on a flat 160 x 160 m map that repeats; `luna/planeta.gdshaderinc` bends it into a sphere around whoever looks, and does nothing in the story. `luna/zonas.gdshaderinc`: the colours of the six places.
- `luna/mariposas.gd`, `luna/peces.gd`: butterflies and fish. `luna/fotos.gd`: the list of things to find and the photos on disk. `luna/visor.gd`: the viewfinder, the shutter and the instant photo: its times are the constants at the top. `luna/instantanea.gd`: the instant camera, built in code, with a stripe for each place. `luna/revelado.gdshader`: the photo develops, pencil first and then watercolour. `luna/album.gd`: the album.
- `luna/brujula.gd`: the compass, a tiny painted planet in the corner. It uses the real map and turns with the gaze; each place is a paper cut-out standing in its true direction, in pencil until it has been visited.
- `luna/arte.py`: draws every sheet (`python luna/arte.py plantas2 peces brujula`). `luna/vistas/`: the album's sketches of what is still to be found.
- `modelos/ella/`: the model of Louise.
- `modelos/sora/`: Sora, copied from AI-Empire (`assets/characters/cleaner`). Her body is based on "Akane", by minto_akayama (CC0).
- `main.tscn`, `main.gd`, `test.gd`, `head.html`: the earlier prototype, 93.7 (motel and radio). Its scene and scripts are left out of the export.

If Godot moves, fix the `GODOT` path in the .bat files that use it.
