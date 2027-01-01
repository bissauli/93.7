<div align="center">

<img src="docs/title.webp" alt="The title screen: a dock over a lilac watercolour river, a bridge and a tree in bloom" width="100%">

# A whisper and a sigh

**A small exploration game.**

*A small tribute to Syd Matters.*

Walk around a tiny watercolour planet and photograph what you find.

`Godot 4.7.2` · `Windows` · `Web` · `v1.7`

</div>

---

## A tiny planet

<img src="docs/night.webp" alt="The clearing at night, under strings of lights and a tangerine moon">

No hurry and no way to lose. Walk straight in any direction and you come back to where you started. The day turns into night, and the moon is a tangerine. You can sit down and watch the afternoon go by, put a record on, or pet the cat.

After dark, meteors fall until morning.

## End & start again

You start as something very small, in the dark, with a song far away. Eat what is smaller than you and stay clear of what is bigger: as you grow, the water clears, you see further and the song gets closer. It lasts as long as the song. Then you walk out of the river, and on the dock there is a camera and a Walkman that somebody left.

<img src="docs/dock.webp" alt="The character on the dock, picking up an instant camera, with a Walkman at the waist">

The pencil sketches in the album are what they saw. Once you have found it all, you can stay for as long as you like, or put everything back where you found it and leave the planet to whoever comes next. If you leave, you choose one photo to stay, and the credits play back things you did. The next one finds your photo, worn out. Start again and the screen crumples into a ball of paper, opens as a page, and there is what the last one wrote. Underneath you can write up to three lines for whoever comes next; they will read it when their turn ends. The last full stop is the drop of ink the next one swims out of. Each note is kept with its round (`before/N/note.txt`).

The very first note, before anybody has written one, can be your own: put it in `luna/musica/original/hoja.txt` before exporting (it stays on this computer, like the original songs).

Nobody is connected to anything: whoever came before is you, on this computer. Leaving never deletes a photo; each round is kept in its own folder (`before/`).

## Going back

Hold the right mouse button (or `R`) and the world runs backwards, up to thirty seconds: the water, the wind, the fish, the meteors, the sound. You stay where you are and keep your photos and tapes. A chalk spiral shows how much is left, and a butterfly walks it back to the centre. Let go and everything carries on from there. The key can be changed in Options.

## An instant camera

<img src="docs/camera.webp" alt="Animation: the camera comes up, the shutter closes, the photo slides out, gets shaken, and develops from pencil to watercolour" width="100%">

There are 34 things to photograph. Hold to raise the camera, let go to take the picture. It slides out, you shake it, and it develops the way everything here is made: pencil first, then watercolour. Every photo is kept in an album: a hardcover full of stickers that lands on the table, opens and turns its pages up to where you left it. Any key hurries it along. Hold the mouse button and drag to turn the pages.

Touch a sketch of something you haven't found and the album tells you what it takes, if it takes anything, like the night or six fish at once. Choose `Take me there` and a small photo stands on the compass, pointing the way.

## Tapes

Somebody left five cassettes around the planet, each in the place its song sounds like, with a handwritten label and a small drawing. *Stone Man* leans on a little man of stacked stones by the river, *Battle of Olympus* on the door in the parchment hills, *Bones* was swallowed by the whale asleep where the sea used to be (touch her head), *Black & White Eyes* rides the swing in the grey wood, and *Tired Young Man* is resting on the bench. A tape goes straight into your Walkman: the lid closes, the key clicks, the tape gets up to speed and the song comes in muffled and slightly out of tune. `F` takes the Walkman out: turn it around, press its keys (play, stop, rewind), turn the orange knob for the volume and pick which tape goes in. Click the tape inside to turn it over: side A is the 8-bit version and side B the original recording, picking up at the same second (the songs themselves are not in this repository, see [Music](#music)). `Q` takes the album out wherever you are. Both keys can be changed in Options.

## Saves

`Saves`, on the title, keeps up to six. Each one has its own photos and tapes: pick one to load it, start a new one, or delete one (it asks first, and on a computer it goes to the recycle bin).

## Six places

<table>
<tr>
<td width="33%"><img src="docs/river.webp" alt="An apple tree in bloom over a lilac meadow"><br><b>The river</b></td>
<td width="33%"><img src="docs/clearing.webp" alt="A picnic blanket with a sleeping cat and two mugs"><br><b>The clearing</b></td>
<td width="33%"><img src="docs/parchment.webp" alt="Cactus-like trees with raised arms on ochre hills, with a patterned fish passing by"><br><b>The parchment hills</b></td>
</tr>
<tr>
<td><img src="docs/tide.webp" alt="A pale whale asleep among red flowers"><br><b>The dry tide</b></td>
<td><img src="docs/wood.webp" alt="A swing with a yellow seat in a grey birch wood"><br><b>The grey wood</b></td>
<td><img src="docs/hill.webp" alt="A bench on a bright green hill at sunset"><br><b>The bright hill</b></td>
</tr>
</table>

The little painted planet in the corner is the compass. It is the real map, it turns as you look around, and each place stands in its true direction: in pencil until you have been there, in colour afterwards.

## On a phone

Play it in the browser: **https://bissauli.github.io/93.7/** (sideways, with headphones).

It is the debug version: the title and the pause have `Unlock all photos`, which fills in the ones you are missing and keeps the ones you took, and the pause has `Look`, other ways of painting the world. Your saves stay in the browser.

Your left thumb walks (push past the edge of the ring to run) and your other thumb looks around. Tap the camera to raise it, drag to aim, `+` and `-` to zoom, and tap it again to take the picture (the `x` puts it away); holding it and letting go works too. Next to something you can touch, the same button becomes a hand: tap it. The spiral runs the world backwards while you hold it, and a tap goes back a moment. At the beginning, hold your finger where you want to swim, or use the same ring; `>>` skips what is only for watching. The note at the end has its own paper keyboard.

`luna/tactil.gd`: the touch controls. `luna/teclado.gd`: the paper keyboard. `luna/alivio.gd`: paints the valley smaller when a phone can't keep up. `web/pagina.html`: the page around the game. Everything that `EXPORTAR.bat` leaves in `build/` (without `build/windows`) is what goes in the `gh-pages` branch.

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

The plants, fish, paper and lettering are drawn by a script, `luna/arte.py`; the sound comes from CC0 recordings; the objects are built in code and painted by shaders.

- `explorar.tscn`, `luna/explorar.gd`: the title, walking, the hour, holding and letting go.
- `luna/valle.gd`: the map. All its sums happen on a flat 160 x 160 m map that repeats; `luna/planeta.gdshaderinc` bends it into a sphere around whoever looks. `luna/zonas.gdshaderinc`: the colours of the six places. `luna/mundo.gd`: the base it grows from.
- `luna/pasto.res`: where every plant goes, worked out in advance so the game opens faster. If you change the map, rebuild it with `godot --headless --path . -s luna/hornear.gd`.
- `luna/instantanea.gd`: the instant camera. `luna/visor.gd`: the viewfinder, the shutter and the photo; its times are the constants at the top. `luna/revelado.gdshader`: the developing.
- `luna/brujula.gd`: the compass. `luna/mariposas.gd`, `luna/peces.gd`: butterflies and fish.
- `luna/fotos.gd`: the list of things to find and the photos on disk. `luna/album.gd`, `luna/cuaderno.gd`: the album. `luna/libro.gd`: the book itself and how it opens; `luna/pagina.gdshader`: its loose pages; `luna/tapa_album.py`: draws the cover out of the game's own art. `luna/vistas/`: its sketches of what is still to be found.
- `luna/tiempo.gd`: going back: the last thirty seconds of the world, and its sound in reverse. `luna/rebobinado.gd`: what it looks like; `luna/vhs.gdshader` is the tape and `luna/tiza.gdshader` the chalk spiral. Shaders read the clock from `AHORA` in `luna/planeta.gdshaderinc`, so they go back too. `luna/meteoro.gdshader`: the meteors.
- `luna/origen.gd`: coming out of the water, and going back in. `luna/comer.gd`: eating and growing, with its light and its song. `luna/bicho.gd`: the character, five hurried drawings of each pose taking turns (Squigglevision); `luna/mano.gdshader` is its ink and watercolour.
- `luna/enseres.gd`: the camera and the Walkman in those two scenes: the same models as in the valley, rendered small and redrawn by `luna/mano.gdshader`.
- `luna/vuelta.gd`: whose turn it is on the planet and what the last one left. `luna/momentos.gd`: records what you do, for `luna/creditos.gd`, which acts it out again in the valley. Its texts are in `PANELES`, at the top.
- `luna/lapiz.gd`: the pencil heard on the title and menus. `luna/sonidos.py`, `luna/grabados.py`: cut the recorded sounds in `luna/sonidos/`. `luna/creditos.py`: prepares the two songs of the round.
- `luna/partidas.gd`: the saves.
- `luna/pantalla.gd`: title and words on screen. `luna/menu.gd`: menus, options and keybinding. `luna/piezas.gd`: the paper pieces. `luna/sonido.gd`: the sound.
- `luna/musica.gd`: the list of songs, which ones were found, and what makes them sound old. `luna/walkman.gd`, `luna/bolsillo.gd`: the Walkman and its animation when a tape is found. `luna/estuche.gd`: the Walkman in your hand and choosing tapes. `luna/cinta.gd`: a tape.
- `luna/modelos.py`: models the album, the camera, the Walkman and the tapes in Blender 5.2, and bakes where ink gathers and edges wear (`blender -b --factory-startup -P luna/modelos.py`, about a minute). `luna/objetos.py` does the same for the things in the valley: the boat, the cat, the lanterns, the blanket, the cushions, the mugs and the note. `luna/modelo.gdshader` paints them all; `luna/modelo.gd` hands out the pieces.
- `luna/canciones.py`, `luna/etiquetas.py`: prepare the songs and draw the labels.
- `test_explorar.gd`, `test_tiempo.gd`, `test_vuelta.gd`: the tests `PROBAR.bat` runs. The checks that listen for music need the songs.

**Adding a song.** Songs are stored clean and aged while they play, so a new one needs no editing:

1. Put `name.ogg` in `luna/musica/`, and `name.webp` with its label (640 x 408).
2. Add its line to `LISTA` in `luna/musica.gd`.
3. Leave it somewhere with `_dejar` in `luna/valle.gd`, and give it a place on the album sheet in `luna/album.gd` (`LUGAR_CASETE`).

Settings are saved in `user://a_whisper_and_a_sigh.cfg`. The first save keeps its songs in `user://music.cfg` and its photos in `user://photos`; the others are in `user://saves/`. The album has a button that opens the folder.

</details>

## Music

The five tapes are 8-bit arrangements of compositions by Syd Matters: *Stone Man*, *Tired Young Man*, *Bones*, *Black & White Eyes* and *Battle of Olympus*. The compositions belong to their authors.

*My Lover's on the Pier* plays while you grow and *End & Start Again*, shortened, over the credits. Both are the original recordings by Syd Matters.

None of that music is in this repository, neither the 8-bit versions nor the originals. Without it the game plays the same: the tapes turn in silence.

In the browser the songs come from YouTube, in its own player, always in sight next to the game: the videos on Syd Matters' channel and the ones YouTube makes for their records (`VIDEOS` in `luna/radio.gd`). *My Lover's on the Pier* starts silent and comes up with the light; *End & Start Again* plays its beginning and jumps to its last part on the same beat as `luna/creditos.py`. If YouTube does not answer, the game goes on without music. `web/pagina.html` has the other half, the one that talks to the player.

Every other sound is a real recording, all of them CC0: see `luna/sonidos/CREDITOS.md`.

Instrument samples: Salamander Grand Piano V3 by Alexander Holm (CC BY 3.0, edited) and Versilian VSCO 2 Community Edition.
