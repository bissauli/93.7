<div align="center">

<img src="docs/title.webp" alt="The title screen: a dock over a lilac watercolour river, a bridge and a tree in bloom" width="100%">

# A whisper and a sigh

**A small exploration game.**

Walk around a tiny watercolour planet and photograph what you find.

`Godot 4.7.2` · `Windows` · `Web` · `v1.3`

</div>

---

## A tiny planet

<img src="docs/night.webp" alt="The clearing at night, under strings of lights and a tangerine moon">

No hurry and no way to lose. Walk straight in any direction and you come back to where you started. The day turns into night, and the moon is a tangerine. You can sit down and watch the afternoon go by, put a record on, or pet the cat.

## An instant camera

<img src="docs/camera.webp" alt="Animation: the camera comes up, the shutter closes, the photo slides out, gets shaken, and develops from pencil to watercolour" width="100%">

There are 35 things to photograph. Hold to raise the camera, let go to take the picture. It slides out, you shake it, and it develops the way everything here is made: pencil first, then watercolour. Every photo is kept in an album: a hardcover full of stickers that lands on the table, opens and turns its pages up to where you left it. Any key skips that.

## Tapes and records

Somebody left three cassettes and a record around the planet, each with a handwritten label and a small drawing. A tape goes straight into your Walkman: the lid closes, the key clicks, the tape gets up to speed and the song comes in muffled and slightly out of tune. Records go on the player in the clearing, with their crackle, and fade as you walk away. What you find stays in the album, and you can play it from there. `F` stops the Walkman and starts it again; `Q` takes the album out wherever you are. Both keys can be changed in Options.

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

The plants, fish, paper and lettering are drawn by a script, `luna/arte.py`; the sound is generated in code, except the songs; the objects are built in code and painted by shaders.

- `explorar.tscn`, `luna/explorar.gd`: the title, walking, the hour, holding and letting go.
- `luna/valle.gd`: the map. All its sums happen on a flat 160 x 160 m map that repeats; `luna/planeta.gdshaderinc` bends it into a sphere around whoever looks. `luna/zonas.gdshaderinc`: the colours of the six places. `luna/mundo.gd`: the base it grows from.
- `luna/pasto.res`: where every plant goes, worked out in advance so the game opens faster. If you change the map, rebuild it with `godot --headless --path . -s luna/hornear.gd`.
- `luna/instantanea.gd`: the instant camera. `luna/visor.gd`: the viewfinder, the shutter and the photo; its times are the constants at the top. `luna/revelado.gdshader`: the developing.
- `luna/brujula.gd`: the compass. `luna/mariposas.gd`, `luna/peces.gd`: butterflies and fish.
- `luna/fotos.gd`: the list of things to find and the photos on disk. `luna/album.gd`, `luna/cuaderno.gd`: the album. `luna/libro.gd`: the book itself and how it opens; `luna/pagina.gdshader`: its loose pages; `luna/tapa_album.py`: draws the cover out of the game's own art. `luna/vistas/`: its sketches of what is still to be found.
- `luna/pantalla.gd`: title and words on screen. `luna/menu.gd`: menus, options and keybinding. `luna/piezas.gd`: the paper pieces. `luna/sonido.gd`: the sound.
- `luna/musica.gd`: the list of songs, which ones were found, and what makes them sound old. `luna/walkman.gd`, `luna/bolsillo.gd`: the Walkman and its animation. `luna/cinta.gd`: a tape or a record in its sleeve.
- `luna/modelos.py`: models the album, the camera, the Walkman, the tapes, the records and the player in Blender 5.2, and bakes where ink gathers and edges wear (`blender -b --factory-startup -P luna/modelos.py`, about a minute). `luna/modelo.gdshader` paints them; `luna/modelo.gd` hands out the pieces.
- `luna/canciones.py`, `luna/etiquetas.py`: prepare the songs and draw the labels.
- `test_explorar.gd`: the test `PROBAR.bat` runs.

**Adding a song.** Songs are stored clean and aged while they play, so a new one needs no editing:

1. Put `name.ogg` in `luna/musica/`, and `name.webp` with its label (640 x 408 for a tape, 640 x 640 for a record).
2. Add its line to `LISTA` in `luna/musica.gd`: `"casete"` or `"vinilo"` picks the effect.
3. Leave it somewhere with `_dejar` in `luna/valle.gd`, and give it a place on the album sheet in `luna/album.gd` (`LUGAR_CASETE` or `LUGAR_DISCO`).

Settings are saved in `user://a_whisper_and_a_sigh.cfg`. The songs you found are in `user://music.cfg`. Photos go to `user://photos`; the album has a button that opens the folder.

</details>

## Music

The five songs are arrangements of compositions by Syd Matters: *Stone Man*, *Tired Young Man*, *Bones*, *Black & White Eyes* and *Battle of Olympus*. The compositions belong to their authors.

Instrument samples: Salamander Grand Piano V3 by Alexander Holm (CC BY 3.0, edited) and Versilian VSCO 2 Community Edition.
