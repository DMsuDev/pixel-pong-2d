# PixelPong2D: documento de diseño

Ping pong 2D frenético entre dos vagonetas que se mueven por raíles. Un tren cruza la cancha por el centro, estorba a la pelota y reparte tanto ayudas como ataques. Se juega entre 2 personas en la misma pantalla o contra la IA.

Los valores con asterisco (*) son puntos de partida que hay que ajustar jugando. El aspecto visual está en [art-style.md](art-style.md).

## Qué tiene que sentir el jugador

- Velocidad: la pelota acelera durante el punto y la espera entre puntos es mínima.
- Control: el jugador apunta la pelota según dónde la golpea.
- Tensión: el tren cambia cada punto, pero siempre avisa antes de pasar.
- Claridad: la pelota y los ataques se distinguen en todo momento.

## Partida

- Gana el primero que llega a 7 goles. La cantidad se puede cambiar antes de empezar*.
- Es gol cuando la pelota sale por el lado de la cancha que defiende el rival. Arriba y abajo rebota.
- Tras un gol, la pelota sale del centro hacia quien lo recibió, en menos de 1 segundo*. El gol estalla donde entró la pelota, y la nueva se forma con chispas en el centro. Si el tren está pasando, sale por encima de él.
- No hay empate ni límite de tiempo*.

## Pelota

- Sale a 380 px/s*, gana un 5 % en cada golpe de vagoneta* y llega como máximo a 680 px/s*.
- El ángulo depende del punto de la vagoneta que toca: el centro la devuelve recta y los extremos la abren hasta 55 grados*.
- Con cada gol vuelve a la velocidad inicial.
- Nada la deja a más de 65 grados*, para que no se quede rebotando arriba y abajo.

## Vagoneta

- Sube y baja por su raíl a 420 px/s*, con el peso de un vagón: tarda 0,3 segundos* en alcanzar esa velocidad y rueda unos 60 px* al soltar la tecla.
- Al cambiar de sentido, primero frena. Si iba rápido, las ruedas sueltan chispas.
- En los extremos del raíl da un rebote corto.
- Tiene dos estados: entera y rota. Cuando se rompe, la portería queda expuesta hasta que reaparece, a los 3 segundos*.
- Al reaparecer, ningún ataque la puede romper durante 1 segundo*.

## Parry

- Un botón hace que la vagoneta contraataque. La roja usa el escudo y la azul los pinchos, con el mismo efecto.
- La ventana de acierto dura 0,15 segundos*. Si se falla, hay que esperar 0,6 segundos* para volver a intentarlo.
- Mientras dura la ventana, devuelve todo lo que toca la vagoneta: varias pelotas y varias balas a la vez.
- Contra un ataque: si se acierta, el ataque vuelve hacia el rival. Si se falla, la vagoneta se rompe.
- Contra la pelota: si se acierta, sale un 12 % más rápida*, sin pasar del máximo. Si se falla, rebota como siempre.

## Tren

Pasa por la vía central en todos los mapas*, cada 12 a 20 segundos*. Una señal junto a la vía avisa 2 segundos antes*: es una campana que empieza a balancearse, y su brasa verde pasa a ser una llama naranja. Cuando el tren sale, vuelve a quedarse quieta. La pelota rebota en los lados de la locomotora y de los vagones. Si la locomotora la pilla en la vía, la aparta hacia un lado.

Hay cinco clases de tren, cada una con 4 vagones en un orden al azar*. Nunca pasan dos trenes seguidos de la misma clase, y el primero de la partida nunca es el de guerra ni el aleatorio.

| Tren | Vagones* |
|---|---|
| De carga | 2 de carga, 1 blindado y 1 de premio |
| De premios | 2 de premio, 1 de carga y 1 blindado |
| De explosivos | 3 explosivos y 1 de carga |
| De guerra | 2 armas distintas al azar, 1 blindado y 1 de premio. Tiene el doble de posibilidades que cada una de las otras clases* |
| Aleatorio | 4 cualesquiera, con armas o sin ellas. Todos los tipos de vagón tienen la misma probabilidad* |

La frecuencia de cada clase se ajusta en el editor, en la lista `Kinds` de la escena `train.tscn`: una clase con un 2 tiene el doble de posibilidades en cada sorteo que una con un 1, y con un 0 no sale. Si solo queda una activa, se repite. Los vagones de cada clase están en su recurso, en `assets/train/kinds/`.

| Vagón | Qué hace |
|---|---|
| Premio | Al recibir un golpe de la pelota, suelta 2 power-ups*. Solo una vez por viaje |
| Explosivo | Al recibir un golpe, enciende la mecha y explota a los 0,8 segundos*. La explosión empuja la pelota, la acelera un 15 %* y rompe los obstáculos cercanos* |
| Carga | Deja 3 cajas, rocas o pinchos* al pasar. Nunca hay más de 6 en la cancha* |
| Blindado | Devuelve la pelota un 10 % más rápida* |
| Cañón | Lleva dos cañones, uno para cada jugador, y cada uno dispara una vez por viaje. Tiene prioridad sobre las torres del castillo, y si su objetivo se rompe vuelve a intentarlo |
| Mortero | Lanza 3 bombas* a sitios marcados de la vía del jugador |
| Ballesta | Dispara un virote recto y rápido a la altura marcada |
| Dragón | Prende fuego a un tramo de la vía durante 2 segundos* |

Los obstáculos que deja el tren aguantan 2 golpes*. Mientras caen, una sombra crece en el sitio donde van a aterrizar. Un reflejo que los cruza cada pocos segundos los distingue del decorado. Nunca caen sobre los raíles de los jugadores*.

### Balas de cañón

Todo disparo, del tren o de una torre, avisa de dónde va a caer con tiempo para reaccionar:

1. **Apuntado** (1 segundo*): el cañón gira hacia su objetivo y suena una mecha. Una línea de puntos enseña la trayectoria y una diana marca el punto de impacto. Los dos siguen a la vagoneta.
2. **Fijado** (0,4 segundos*): la línea y la diana se quedan quietas y parpadean, con otro sonido. La dirección ya no cambia.
3. **Disparo:** fogonazo, humo, retroceso del cañón y una vibración corta de cámara. La bala deja una estela y tarda al menos 0,7 segundos* en llegar.
4. **Impacto:** la diana se cierra a medida que llega la bala, para marcar el momento del parry. El acierto, la rotura y el fallo se ven y suenan distintos.

- El aviso usa el color del jugador amenazado, además de la forma y el sonido, y no tapa la pelota.
- Una bala devuelta con parry enseña al momento su nueva línea y su diana, y también tarda al menos 0,7 segundos* en llegar.
- Nunca hay dos disparos fijados a la vez contra el mismo jugador*.
- El jugador puede apartarse de la línea o hacer parry*.
- Si la bala alcanza la vagoneta, la rompe, salvo que el jugador acierte el parry. En ese caso, la bala vuelve hacia el rival, que también puede hacer parry.
- Las balas pasan por encima de la pelota sin moverla.
- Una bala puede apuntar a cualquiera de las dos vagonetas del jugador.
- Si una bala encuentra un obstáculo, lo rompe y desaparece. El jugador puede cubrirse detrás.

### Armas del tren

En el tren de guerra, cada arma empieza por un jugador distinto. Si le da tiempo, después ataca también al otro. Todas avisan con las dianas y los puntos de los cañones, en el color del jugador amenazado, y cumplen las mismas reglas que las balas salvo en lo que sigue.

| Arma | Aviso | Defensa |
|---|---|---|
| Mortero | Tres dianas en la vía, la primera donde está la vagoneta. La primera bomba sale a los 0,6 segundos*, las otras cada 0,5* y cada una tarda 0,95* en caer | Moverse entre las dianas o hacer parry. Los obstáculos no protegen, porque las bombas pasan por encima |
| Ballesta | Una línea recta a la altura donde está la vagoneta, al menos 1 segundo* antes. El virote sale cuando el vagón llega a esa altura | Moverse, hacer parry o cubrirse detrás de un obstáculo |
| Dragón | Una línea y dos dianas, una en cada punta del tramo, 1 segundo* antes | No entrar en el tramo. Un parry protege mientras dura, pero no devuelve nada. El escudo apaga el fuego |

## Power-ups

Salen del vagón de premio. Los recoge la vagoneta al tocarlos, y se deslizan hacia el lado del último jugador que golpeó la pelota*. Duran 6 segundos*, salvo que se indique otra cosa.

| Power-up | Efecto |
|---|---|
| Velocidad | La vagoneta se mueve un 50 % más rápido* |
| Imán | Atrae la pelota hacia la vagoneta cuando está a menos de 190 px* |
| Multibola | Añade 2 pelotas* hasta el siguiente gol |
| Vagoneta grande | Cubre más portería |
| Escudo | Levanta una fila de escudos detrás de la vagoneta. Para 1 gol o 1 ataque*, y después se rompe |
| Congelar | El rival se mueve a la mitad de velocidad* |
| Raíles espejo | Añade una segunda vagoneta que se mueve al revés. No sale en los mapas que ya tienen dos vías |

Con varias pelotas en juego, cada una que entra suma un gol. El punto termina cuando sale la última*.

## Mapas

Cada mapa cabe entero en la pantalla. Se elige uno o se juega al azar.

| Mapa | Particularidad |
|---|---|
| Taberna | Solo el tren. Es el mapa para aprender |
| Calabozo | Raíles espejo siempre activos |
| Castillo | Cuatro torres con cañón, dos arriba y dos abajo, además del tren. Cada una dispara al jugador del otro lado, cada 18 a 32 segundos* |
| Caverna | 4 cristales* en los que la pelota rebota y sale un 10 % más rápida*. Están colocados igual para los dos jugadores |

- Raíles espejo: cada jugador lleva otra vagoneta en un raíl interior, que se mueve en dirección contraria. Cada mapa tiene en el editor una lista, `Rails`, para elegir una vía (`One`) o dos (`Two`). El power-up añade la segunda durante la partida. Si una de las dos se rompe, la otra sigue jugando*. Cuando una bala rompe la del power-up, su raíl se desmonta y el power-up termina. La de un mapa con dos vías reaparece como la principal. Una cadena une las dos: avanza y gira sus engranajes cuando se mueven.
- Día y noche: un ciclo de 60 segundos* que solo cambia la luz. Cada mapa elige en el editor cuándo empieza la partida, con la lista `Starts At`: amanecer, día, atardecer o noche. Todos empiezan al atardecer, unos 10 segundos antes de que sea de noche*. En la caverna siempre es de noche.

## Modos

- 2 jugadores en el mismo equipo.
- 1 jugador contra la IA, en fácil, normal o difícil. Cambian el tiempo de reacción, el error al calcular la pelota, el acierto en el parry y la rapidez para esquivar las balas, las armas del tren y el fuego. La IA cumple las mismas reglas que el jugador.
- Un modo estilo Arkanoid llegará mucho más adelante y no forma parte de esta versión.

## Controles

Se pueden cambiar en los ajustes*.

| Acción | Jugador 1 | Jugador 2 |
|---|---|---|
| Subir y bajar | W y S* | Flechas arriba y abajo* |
| Parry | D* | Flecha izquierda* |
| Pausa | Esc* | Esc* |

También se puede jugar con mando*: el stick o la cruceta mueven, el botón inferior hace el parry y Start pausa. Los botones se cambian en los ajustes, igual que las teclas, y el stick siempre mueve. En los menús, cada empujón del stick es un paso; si se mantiene, repite tras una pausa corta.

El juego sigue al último dispositivo usado. Los ajustes y la ayuda de la partida cambian solos entre teclas y botones, y en la partida cada jugador tiene el suyo.

Con dos mandos, cada jugador lleva uno. Con uno solo, los ajustes dicen quién lo lleva, y contra la IA siempre es del jugador 1.

El mando vibra en los momentos fuertes, y solo el del jugador al que le pasan: cuando se rompe una de sus vagonetas, cuando el
dragón le quema la vía, cuando una bala, una bomba o un virote cae en su lado, cuando le meten un gol y cuando hace un parry. La
explosión del vagón de TNT la sienten los dos. Un golpe normal de la pelota no vibra. La IA no hace vibrar ningún mando. La
fuerza se elige en los ajustes, y con 0 se quita.

La primera vez que alguien juega, sus teclas aparecen alrededor de su vagoneta: subir encima, bajar debajo y el parry delante.

- Cada tecla se enciende al pulsarla. Desaparecen cuando se han probado las tres, o a los 6 segundos*.
- El primer saque espera a que se vayan. El tiempo no cuenta con el portón cerrado ni en pausa.
- Contra la IA solo las ve el jugador. El jugador 2 las ve la primera vez que juega una segunda persona.
- Enseñan la tecla elegida en los ajustes, o el stick y el botón del parry si se usa un mando.
- En los ajustes se puede pedir que salgan en todas las partidas.

## Menú y ajustes

- El menú principal lleva a 2 jugadores, contra la IA, ajustes y salir, y enseña la versión del juego en una esquina. Antes de jugar se eligen el mapa y, contra la IA, la dificultad.
- Los menús son carteles de madera colgados de cadenas. Caen al abrirse, se mecen, y un torno los sube al cerrarse.
- Al empezar, el título cae sin la O. La vagoneta roja lanza la pelota y completa el nombre.
- Detrás del menú principal las vagonetas juegan solas, y el tren hace temblar los carteles al pasar.
- Al elegir el mapa, el fondo del menú cambia a ese mapa. Con la opción al azar, los mapas se van turnando.
- Al elegir una opción, la bola de fuego golpea su cartel y los de debajo se sueltan y caen. Los del menú siguiente bajan sin esperar.
- Entre el menú y la partida se cierra un portón de dos hojas, una roja y otra azul, y detrás carga la pantalla siguiente. Al jugar muestra el mapa y los goles. En la revancha va más rápido, y al volver al menú va más despacio y sin cartel.
- El portón de madera es el de la taberna. El calabozo, el castillo y la caverna tienen un muro de piedra. Al salir de una partida se cierra el de su mapa. Con el mapa al azar se entra por el de la taberna.
- El portón cerrado es también la pantalla de carga y la imagen de arranque. La bola de su cerradura crece mientras carga y se prende al terminar. No empieza a abrirse hasta que los efectos de la pantalla siguiente se han dibujado una vez, para que el primero no dé un tirón.
- Mientras el portón está cerrado no responde ninguna tecla. Al empezar a abrirse, sí.
- La pausa detiene todo y su cartel responde al momento, sin esperar a la animación.
- Los ajustes se guardan solos: pantalla completa, tamaño de la ventana, ajuste de la imagen, V-Sync, límite de FPS, calidad, volúmenes, vibración de cámara, vibración del mando y controles.
- La primera vez, la ventana se abre en el mayor múltiplo de 960x540 que quepa. Después se estira o se maximiza a mano, y el juego recuerda su tamaño. Si no cabe en la pantalla, o si baja la resolución, se encoge sola.
- En ventana, la imagen crece con ella sin deformarse. A pantalla completa, los píxeles son exactos. Si la pantalla no es múltiplo de 960x540, sobran franjas negras, y solo entonces los ajustes dejan elegir que la imagen la llene.
- La calidad es alta o baja, y cambia solo las luces. Baja apaga las antorchas, la lava, los haces de la caverna, los cristales de adorno, las setas y los obstáculos, y aclara la sala para que se vea bien de noche. La pelota, las vagonetas y los avisos tienen luz siempre.
- Todo el texto del juego está en inglés.

## Audio

- Efectos propios, salvo el parry y la explosión, que usan grabaciones libres (CC0) y tienen varias tomas. El volumen de la música, los efectos y la interfaz se ajusta por separado.
- La música está compuesta para el juego y tocada con grabaciones libres de instrumentos reales. El menú tiene un vals tranquilo, la taberna un baile y los demás mapas un tema de combate. Al ganar suena un final corto.
- La música baja un momento con los goles y con la explosión del vagón*.
- La pelota suena más aguda cuanto más rápido va*.
- El aviso del tren y el de los cañones se oyen antes de que ocurran.
