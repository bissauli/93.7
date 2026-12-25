<div align="center">

<img src="docs/title.webp" alt="The title screen: a lilac watercolour riverbank, a dock, and a basket with apples and one tangerine" width="100%">

# A whisper and a sigh

**A short game about letting someone go without ceasing to love them.**

One gesture: you hold, and you let go.

`Godot 4.7.2` · `Windows` · `Web` · `v1.1`

</div>

---

## Two ways in

<table>
<tr>
<td width="50%" valign="top">
<img src="docs/story.webp" alt="Louise's basket on the path to the dock. The first verse reads: Louise went swimming in the river in the morning">
<h3>Story</h3>
Louise walks down to the river with a basket full of apples and a tangerine. Four stanzas, about five minutes. Holding and letting go mean something different in each one.
</td>
<td width="50%" valign="top">
<img src="docs/night.webp" alt="The clearing at night, under strings of lights and a tangerine moon">
<h3>Explore</h3>
A tiny planet with no story and no hurry. Walk straight in any direction and you come back to where you started. The day turns into night, and the moon is a tangerine.
</td>
</tr>
</table>

## An instant camera

<img src="docs/camera.webp" alt="Animation: the camera comes up, the shutter closes, the photo slides out, gets shaken, and develops from pencil to watercolour" width="100%">

There are 35 things to photograph. Hold to raise the camera, let go to take the picture. It slides out, you shake it, and it develops the way everything here is made: pencil first, then watercolour. Every photo is kept in an album.

## Six places

<table>
<tr>
<td width="33%"><img src="docs/river.webp" alt="An apple tree in bloom over a lilac meadow"><br><b>The river</b></td>
<td width="33%"><img src="docs/clearing.webp" alt="A picnic blanket with a sleeping cat, two mugs and a record player"><br><b>The clearing</b></td>
<td width="33%"><img src="docs/parchment.webp" alt="Cactus-like trees with raised arms on ochre hills, with a patterned fish passing by"><br><b>The parchment hills</b></td>
</tr>
<tr>
<td><img src="docs/tide.webp" alt="A pale whale asleep among red flowers"><br><b>The dry tide</b></td>
<td><img src="docs/wood.webp" alt="A swing with a yellow seat in a grey birch wood"><br><b>The grey wood</b></td>
<td><img src="docs/hill.webp" alt="A bench on a bright green hill at sunset"><br><b>The bright hill</b></td>
</tr>
</table>

The little painted planet in the corner is the compass. It is the real map, it turns as you look around, and each place stands in its true direction: in pencil until you have been there, in colour afterwards.

## Running it

You need [Godot 4.7.2](https://godotengine.org/). Open `project.godot` and press play.

On Windows there are shortcuts. If Godot lives somewhere else on your machine, fix the `GODOT` path inside them first.

| File | What it does |
|---|---|
| `EDITAR.bat` | Opens the project in Godot |
| `PROBAR.bat` | Plays the whole game without a window and says if anything fails |
| `EXPORTAR.bat` | Builds the web version and the Windows `.exe`, and copies the `.exe` to the desktop (needs the export templates) |
| `JUGAR.bat` | Serves the exported web version at `http://localhost:8937` (needs Node, and `EXPORTAR.bat` run first) |

<details>
<summary><b>How it is built</b></summary>

<br>

The plants, fish, paper and lettering are drawn by a script, `luna/arte.py`; the sound is generated in code; the objects are built in code and painted by shaders.

**Story**
- `juego.tscn`, `luna/juego.gd`: the story, step by step. `luna/louise.gd`: pose, gestures and crying.
- `luna/mundo.gd`, `luna/arbol.gd`, `luna/cama.gd`: the places. `luna/sonido.gd`: the sound.
- `HISTORIA.md`: the whole story, written out. **It gives everything away.**

**Explore**
- `explorar.tscn`, `luna/explorar.gd`: walking, the hour, holding and letting go.
- `luna/valle.gd`: the map. All its sums happen on a flat 160 x 160 m map that repeats; `luna/planeta.gdshaderinc` bends it into a sphere around whoever looks. `luna/zonas.gdshaderinc`: the colours of the six places.
- `luna/instantanea.gd`: the instant camera. `luna/visor.gd`: the viewfinder, the shutter and the photo; its times are the constants at the top. `luna/revelado.gdshader`: the developing.
- `luna/brujula.gd`: the compass. `luna/mariposas.gd`, `luna/peces.gd`: butterflies and fish.
- `luna/fotos.gd`: the list of things to find and the photos on disk. `luna/album.gd`: the album. `luna/vistas/`: its sketches of what is still to be found.

**Shared**
- `luna/pantalla.gd`: title, verses, voices and marks. `luna/menu.gd`: menus, options, keybinding and the save file. `luna/cuaderno.gd`, `luna/piezas.gd`: the memory gallery and the paper pieces.
- `luna/arte.py`: `python luna/arte.py plantas2 peces brujula` redraws those sheets.
- `modelos/ella/`: Louise. `modelos/sora/`: Sora.
- `test_juego.gd`, `test_explorar.gd`: the tests `PROBAR.bat` runs.

Each stanza is a checkpoint, saved in `user://a_whisper_and_a_sigh.cfg`. Photos go to `user://photos`; the album has a button that opens the folder.

`main.tscn`, `main.gd`, `test.gd` and `head.html` are the earlier prototype, 93.7, which gave the repository its name. They are left out of the export.

</details>

## Credits

Sora's body is based on "Akane", by minto_akayama (CC0).
