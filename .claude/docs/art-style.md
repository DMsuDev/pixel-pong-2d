# Estilo de arte

Pixel art medieval de taberna desgastada, visto desde arriba. La piedra es fría, y la madera y el fuego son cálidos.
Las imágenes de referencia son `.claude/previews/32_big_tavern_day.png` y `.claude/previews/32_big_tavern_night.png`.

## Paleta

Los sprites se dibujan solo con estos colores, de la sombra a la luz. La iluminación puede teñirlos en pantalla. Las sombras van hacia violeta o azul y las luces hacia dorado.

- Piedra: `#1f1a2b` `#332c42` `#4a4258` `#645b6c` `#82777f` `#a59a94` `#cbbfa9`
- Madera: `#2e1a2b` `#4b2a34` `#6e3f3a` `#935a42` `#b5784b` `#d49a5c` `#eec07c`
- Hierro: `#20203a` `#383c5c` `#586484` `#8494a8` `#b6c4c8` `#eef0dc`
- Hierro negro, locomotora: `#0f0d13` `#1c1a20` `#2c2a30` `#444147` `#6f6a6c` `#b0a89c`
- Tierra bajo las vías y las tablas rotas: `#17131f` `#241d2b` `#352b38` `#4a3e46` `#625458`
- Musgo: `#16242a` `#223a34` `#35573d` `#527a45`
- Rojo, jugador 1: `#4a1236` `#84203f` `#c03a42` `#e8664c` `#f9a06c`
- Azul, jugador 2: `#1e2058` `#2b438c` `#3b74bc` `#58a8d8` `#a0dce4`
- Fuego: `#6e1c34` `#b43a2c` `#e86a28` `#f8a53a` `#fcd868` `#fff6cc`
- Verde: `#1c4040` `#2f7048` `#64a84c` `#b4d868` `#ecf6b0`
- Cristal violeta: `#2a1648` `#4e2a86` `#8048c0` `#b884e8` `#ecd0ff`
- Roca de caverna: `#17141f` `#2a2530` `#423a42` `#5e5352` `#7d6f66` `#a39483`
- Piedra de castillo: `#221f2e` `#3c3a4c` `#5d5b6a` `#82807f` `#a8a494` `#ccc6ac`
- Hueso: `#3a2f3a` `#6c5c58` `#a3927c` `#d4c6a4` `#f2ead0`
- Agua: `#0f1a2c` `#16304a` `#22536b` `#3f8a96` `#9ad8d0`
- Humo: `#332c42` `#574e62` `#756b78` `#978c93`
- Sombra del interior de los muros: `#0b0911` `#100d18` `#171322` `#201b2d`
- Tonos intermedios para suelos y ladrillos: `#574e62` `#7f4c3e` `#a2684a` `#ab704a` `#c3884f`

Los shaders de fuego y humo toman sus colores de `assets/effects/pixel_fire.gdshaderinc`. Si aquí cambia un tono de Fuego o de Humo, se cambia también allí.

## Reglas

- Cada material se sombrea con su propia familia. Una sombra de madera nunca usa grises de piedra.
- La luz viene de arriba a la izquierda.
- Ningún contorno es negro. Todo lo que se mueve, se puede golpear o decora la sala lleva un contorno de 1 px del color del material que toca: marrón en la madera y el latón, azul en el hierro, granate en la tela roja. Cada material usa un tono para el contorno y otro más claro para el lado de la luz, arriba a la izquierda:
  - Madera y latón: `#6e3f3a`, con luz `#935a42` en la madera y `#b5784b` en el latón.
  - Hierro: `#383c5c`, con luz `#586484`. Piedra: `#4a4258`, con luz `#82777f`.
  - Roca de caverna: `#423a42`, con luz `#7d6f66`. Piedra de castillo: `#4a4258`, con luz `#82807f`.
  - Hueso: `#6c5c58`, con luz `#a3927c`. Musgo: `#35573d`, con luz `#527a45`.
  - Rojo: `#84203f`, con luz `#c03a42`. Azul: `#2b438c`, con luz `#3b74bc`. Verde: `#2f7048`, con luz `#64a84c`. Violeta: `#4e2a86`, con luz `#8048c0`.
- Las vagonetas llevan el contorno sin el lado claro, para que se separen mejor del suelo.
- Las líneas entre dos piezas de un mismo sprite usan el tono oscuro de su familia. En el hierro son `#1e2058`.
- Los suelos, los restos sueltos del suelo, el fuego, los cristales y las setas no llevan contorno.
- Las grietas y los bordes de la cancha usan el tono de sombra de su suelo, nunca negro.
- Los objetos apoyados en el suelo llevan al pie una sombra de contacto y restos de ese suelo: astillas, piedras y musgo en la taberna, musgo y piedras en el calabozo, hierba y piedras en el castillo y trozos de roca en la caverna. Hay tres variantes por tamaño, en `ground_*`.
- El blanco cálido `#fff6cc` se reserva para lo importante: el núcleo de la pelota, el parry, los golpes y los iconos.
- La trama de puntos solo une dos bandas de color. No se rellena un área entera con ella, salvo al reaparecer.
- Rojo y azul identifican a los jugadores. El decorado no los usa en piezas grandes cerca de la cancha.
- La pelota tiene que ser lo más visible de la pantalla, también sobre la madera clara.

## Volumen y materiales

- Ninguna pieza es un rectángulo de color liso. Cada una tiene altura: biseles, curvas y sombras de unas partes sobre otras.
- Los objetos se ven desde arriba y un poco de frente, así que enseñan la tapa y la cara delantera.
- Madera: tablones separados, vetas y tono distinto en cada tabla.
- Hierro: canto claro arriba y remaches.
- Tela: pliegues verticales, ribete de latón y emblema.
- Piedra: bloques con junta oscura y bisel, cada uno de un solo tono. Gemas y cristal: un brillo pequeño arriba a la izquierda.
- Nada de ruido ni manchas al azar: cada píxel suelto tiene que ser algo reconocible, como un clavo, una veta o musgo.
- Barriles, cajas y antorchas comparten luz, sombra y contorno con la sala. No pueden parecer pegados encima.
- Un detalle que no se distingue a tamaño real se quita.
- Los obstáculos del tren son una caja con marco de hierro y candado, una roca con pepitas de oro y una barrera de estacas con punta de hierro. Se distinguen del decorado por un reflejo fino en `#fff6cc` que los cruza en medio segundo cada 2,4 segundos, y por una luz suave de energía 0.5. El reflejo lo dibuja un shader, `glint`, en píxeles enteros, y se ve igual de noche. Nada del decorado lleva ese reflejo.
- Mientras un obstáculo cae, su sombra crece en el suelo. Al aterrizar levanta un anillo de polvo con los tonos de Humo.
- En la franja de la cancha donde caen los obstáculos no hay agujeros, cráteres ni escombros. En el resto de la cancha son pocos.
- La señal del tren es una campana de latón en un marco de madera, con un brasero al pie. En reposo cuelga quieta sobre una brasa verde. Con el aviso se balancea y el brasero arde en naranja. Lleva al pie los restos de suelo del mapa, como un barril. El semáforo antiguo se conserva en `train_signal.*`, sin usar.
- Las armas del tren van sobre la plataforma de tablones del cañón, una para cada lado: el mortero es un caldero de hierro con boca de latón, la ballesta es de madera con herrajes de latón y el dragón es una cabeza de hierro negro con cuernos de hueso.
- El fuego del dragón lo dibuja un shader, `fire`, en píxeles enteros y con los colores de Fuego. Sale estrecho de la boca y se abre al llegar a la vía. No lleva contorno.
- Todas las armas avisan con la misma línea de puntos y la misma diana. No se inventan marcas nuevas.
- El humo es una columna de bolas con volumen, en bandas planas y opacas. Se queda atrás, crece y se deshace en trozos. No puede tapar la pelota ni el tren.
- Las explosiones del gol y de las balas las dibuja un shader, `blast`, como el humo del tren: bolas de fuego que se vuelven humo, tablones, hierros, brasas y una onda en el suelo. No llevan contorno y son iguales en todos los mapas. La del gol se abre hacia la cancha.
- Los efectos se dibujan en tres capas. Los cráteres van en el suelo, debajo de los obstáculos, las vagonetas y el tren. La explosión del vagón, la recogida de un power-up, el polvo y los restos van por encima del tren y de las vagonetas, pero nunca tapan la pelota. El parry, los impactos, el fogonazo y las explosiones del gol y de las balas van por encima de todo.
- Una bala que falla deja un cráter con el borde al rojo, que se enfría y desaparece en 3 segundos. Va debajo de las vagonetas y del tren.

## Luz

- Los sprites con volumen llevan un mapa de normales, para que la pelota, las antorchas y las explosiones los iluminen.
- El fuego, el humo y los destellos no lo llevan, porque la luz no los sombrea.
- Ninguna luz pasa de energía 1.0 y ningún color pasa de 1.0. Las zonas quemadas borran el dibujo.
- Los efectos grandes, como los rayos de las ventanas, se mezclan con el fondo. No se suman a él.
- El `WorldEnvironment` no usa ACES ni ningún otro filtro de color, para que la paleta se vea como está dibujada.
- De noche el fondo es azul oscuro y cada antorcha llega a energía 1.0, con un charco de luz cálida bien marcado a su alrededor. La referencia es `.claude/previews/24_castle_night.png`. Su luz usa `torch_bands`, que tiene el centro ancho y cae rápido. Si falta luz, se aumenta el alcance (`torch_reach`) o se añaden antorchas.
- Cada mapa tiene su propia luz: farol de hierro y cristal en la taberna, cesta de hierro con brasas en el castillo, cuenco colgado de cadenas en el calabozo y lámpara de minero de latón en la caverna. Cada una tiene dos fotogramas: el 0 cuelga de la pared y el 1 se apoya en el suelo.
- Los faroles de la caverna se quedan en energía 0.65, porque los del marco de la mina están muy juntos y su luz se suma. La de la señal del tren es de 0.6.
- Las antorchas azules (`torch_cold`) son del calabozo y van junto a las ventanas y las celdas.
- Si algún día hay resplandor (glow), su intensidad queda por debajo de 0.3 y su umbral en 1.1 o más.
- Con calidad baja no hay luz de antorchas, y el ambiente se aclara un 35 % (`low_quality_light`). Toda luz nueva de adorno va en el grupo `high_lights`, que solo se enciende con calidad alta.
- Las luces no proyectan sombras. Los objetos llevan solo su sombra de contacto.
- Las luces fijas nunca están quietas: la antorcha tiembla, la lava respira despacio y cada cristal late a su ritmo. Solo bajan desde su energía, nunca la superan, y no hay destellos bruscos.
- Un bloque de tiles recibe 16 luces como mucho. Si un mapa tiene más, se baja el `Rendering Quadrant Size` de sus capas para que ninguna se pierda.
- Cada vagoneta lleva una luz suave, de energía 0.4, para que se distinga también de noche.

## Día y noche

- La partida pasa por amanecer, día, atardecer y noche, y vuelve a empezar. La duración del ciclo es ajustable.
- El sol y la luna entran por las mismas ventanas con rejas. Los rayos giran con la hora y llevan polvo. El castillo está al aire libre: sus rayos son anchos, de borde suave y sin rejas.
- De día la luz es cálida y las antorchas alumbran poco. De noche todo se enfría y mandan las antorchas y la luna.
- La caverna es la excepción: siempre es de noche. La alumbran la lava, los cristales, las setas, las antorchas y dos haces de luz que caen por huecos del techo. Los haces son anchos, de borde suave y sin rejas. La referencia de su aspecto es `.claude/previews/25_cavern_day.png`.
- El cambio es gradual. La pelota, las vagonetas y los marcadores se leen igual de bien a cualquier hora.

## Tiles y hojas de sprites

Los mapas se pintan en el editor con tiles. Ningún mapa es una imagen fija.

- Cada tile mide 20x20. Las tablas y los ladrillos encajan en esa medida.
- Muro, bordillo, suelo roto y líquido tienen los 47 casos de bordes y esquinas, también las piezas de un solo tile.
- Los suelos traen un bloque de 6x4 variantes que se repite sin costuras, y otro de 12x8 para piedras grandes e irregulares.
- Los cuatro temas usan la misma posición para cada tile, así que un mapa cambia de tema al cambiar la textura.
- La vía tiene tramos rectos, gastados, curvas, cruce y topes. Los gastados son tres en cada vía: tablón partido, torcido y con un extremo perdido. El tablón roto conserva su grosor, para que no parezca un palo. La cadena y los engranajes del raíl espejo van en piezas aparte.
- Los barriles, las antorchas, los estandartes y demás objetos son sprites sueltos, con fondo transparente.
- Cada objeto tiene una hoja: una fila por animación y todos los fotogramas del mismo tamaño.
- En la caverna, los tiles de muro, bordillo y líquido solo marcan dónde hay algo. Su mapa de normales guarda la distancia al borde, y un shader dibuja encima una orilla irregular que cruza los tiles. El material va en cada capa: `cave_wall`, `cave_face`, `cave_ledge`, `lava` y `pool`.
- El muro del castillo es un adarve ancho de losas con almenas claras en cada lado abierto, y llega hasta el borde de la pantalla. Las cuatro torres son rectangulares y forman parte del muro, dos arriba y dos abajo. Tienen las mismas losas y almenas, y una plataforma de tablones con marco de hierro para el cañón. Las de arriba enseñan su frente, con esquinas de piedra y una saetera, y tienen una antorcha a cada lado. Las de abajo se ven por detrás, así que solo enseñan la plataforma. Un contrafuerte cierra el muro junto a la vía del tren.
- El musgo sale de las juntas del suelo: mucho en el castillo, menos en el calabozo y solo en el pasillo de la taberna.
- El muro de la caverna son rocas sueltas que se pierden en la oscuridad. No tiene contorno recto. Su cara es roca vertical en columnas, más oscura que el suelo y con sombra al pie. Nunca repite la forma de las losas del suelo.
- El agua y la lava tienen 6 fotogramas. El bloque de 47 casos se repite de lado, una vez por fotograma.
- Los power-ups son medallas con aro en relieve y un brillo que da la vuelta. El icono no lleva sombra, porque lo descentra a la vista.
- La O del título es un aro de hierro con ocho remaches de latón, como el del portón. Dentro arde una bola de fuego con el núcleo redondo y las llamas hacia arriba. Son dos sprites, `title_ring` y `title_ball`: el aro cae con el cartel y la bola llega cuando la lanza la vagoneta. El núcleo de la bola va en el centro de su lienzo.
- La bola que marca la opción de los menús es un cometa pequeño, sin contorno.
- Las teclas que enseñan los controles son de hierro, con el hueco oscuro y la letra en `#fff6cc`. Al pulsarlas pasan a los colores de Fuego. Del mando se dibujan el stick, la cruceta y los cuatro botones, con el elegido más grande y claro, sin letras de ninguna marca. Los demás botones llevan su nombre en una tecla. Los ajustes usan los mismos iconos. Van en la capa del marcador, para que la noche no las oscurezca.
- El marcador de cada jugador es una bandera de su color, con ribete y borlas de latón, colgada de una barra de madera con topes de hierro. El número va en el centro de la tela, y nada más la adorna.
- La pelota no tiene hoja: un shader dibuja su fuego en píxeles enteros y con los colores de Fuego. La cola sigue el camino real de la pelota, se dobla en los rebotes y crece con la velocidad. Antes del saque la pelota es una brasa sin cola, más caliente por el lado hacia el que va a salir. Al salir suelta chispas hacia atrás y la cola crece.
- Las chispas de las ruedas son píxeles sueltos de 2x2 en `#fcd868`, cortas y lejos de la pelota.
- Cada pelota nueva se forma con chispas que giran hacia dentro, se juntan y brillan un instante antes de quedar en brasa.
- El escudo es una fila de ocho escudos altos del color del jugador. Salen del suelo uno tras otro, desde el centro, y se rompen desde el punto del golpe.
- El portón tiene dos dibujos, `tavern_*` y `castle_*`, con una hoja roja y otra azul cada uno. El de la taberna es de tablones con marco de hierro, vigas cruzadas y faroles. El del castillo es un muro de bloques con musgo, y los del centro encajan como dientes al cerrar. En los dos, un estandarte lleva el escudo en la hoja roja y tres lanzas en la azul, y la bola de fuego va en el centro de un aro partido en dos. Llevan la luz ya pintada, así que son la excepción a los colores de la paleta, y no llevan mapa de normales. Si cambia el de la taberna, se vuelve a sacar la imagen de arranque con `tools/draw_boot.gd`.
- El icono es un escudo de hierro, mitad rojo y mitad azul, que la bola de fuego parte al chocar en diagonal. No tiene fondo ni marco cuadrado. En la grieta asoma la madera, y las dos mitades se abren hacia fuera. Los tamaños de 16, 24, 32, 48, 64 y 128 px se dibujan por separado, con menos detalle cuanto más pequeños. El de 256 es el de 128 al doble, y `tools/build_icon.gd` los junta en `icon.ico`.
- Cada hoja lleva al lado su mapa de normales, con la misma distribución. El fuego, el humo y los destellos no lo necesitan.

## Tamaños

La pantalla mide 960x540 y nada se escala ni se rota fuera de la rejilla de píxeles. Son tamaños de lienzo.

- Tile: 20x20. Un mapa que llena la pantalla mide 48x27 tiles.
- Vagoneta: 96x84, con sitio para el parry y los restos.
- Vagoneta grande: 128x112. Vagoneta del raíl espejo: 80x70.
- Locomotora: 58x128. Vagones: 56x100, también los de las armas. Señal del tren: 44x56.
- Pelota: cabeza de unos 24 px, con un núcleo claro de 12 px. La cola llega a unos 90 px a velocidad máxima. Bala de cañón: 16x16. Bomba: 20x20. Virote: 44x14.
- Power-ups: 24x28, con su sombra. La medalla mide 23 px de ancho, para tener un píxel central, y su icono mide un número impar de píxeles y se centra en él. Cada escudo de la fila: 34x42, uno cada 40 px. Barriles y cajas: unos 20x22.
- Marcador: 61x82, con un ancho impar para que el número tenga una columna central. El número mide 35 px de alto con una cifra y 28 con dos. Aro del título: 53 px de diámetro, la altura de las letras, a 8 px de la P y de la N, en un lienzo de 96x96.
- Teclas de los controles: 24x26, y más anchas si el nombre es largo. Chispa del parry: 17x17.
- Obstáculos: 56x48. Su sombra: 48x20. Polvo al aterrizar: 72x36.
- Explosión y parry: 80x80. Impacto: 56x56. Fogonazo y recogida: 48x48. Diana: 40x36.
- Humo del tren: lo dibuja un shader, con bolas de 14 a 35 px de ancho. Antorchas: 28x44. Llama: 16x24, con una versión pequeña para los faroles. Celda del calabozo: 84x40. Huesos: 26x16.
- Hoja del portón: 480x540, y 506x540 la del castillo, por los bloques que sobresalen. Hueco de la bola: unos 80 px de ancho.
- Torre: plataforma de 92x78, con el cañón en el centro, y frente de 92x46. Cañón: 80x80, con 64 direcciones ya dibujadas. Contrafuerte del castillo: 28x104.
- Mortero: 36x36. Ballesta: 56x48. Cabeza de dragón: 56x44. Tramo de vía en llamas: 92 px de largo.
- Cristal en el que rebota la pelota: 50x44, con facetas de un solo tono. Cristal de adorno: 36x30. Losa rota de cada uno: 84x60 y 64x46. Setas: 44x36.
- Los cristales de la caverna salen de una losa rota: grieta oscura detrás, trozos de piedra delante del pie y vetas en las grietas. El borde de esas piedras usa los tonos de las juntas del suelo, nunca negro. El pie del cristal es más oscuro que la punta. No hay dos iguales juntos.
- Las setas, las estalagmitas y las piedras de la caverna llevan su sombra de contacto en el sprite. Las setas llevan además una mancha de musgo.
