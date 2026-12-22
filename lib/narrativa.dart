/// Textos: capítulos, personajes y móviles. Para cambiar el tono del juego basta con este archivo.
library;

const oficios = ['florista', 'ilusionista', 'novelista', 'cocinero', 'vidente'];

typedef Capitulo = ({String titulo, String novedad});
const capitulos = <int, Capitulo>{
  1: (titulo: 'Tres invitados', novedad: 'Dibuja la noche y evita el crimen.'),
  2: (titulo: 'Llega el cocinero', novedad: 'Ahora son cuatro invitados, cuatro salas y dos cartas.'),
  3: (titulo: 'Una hora más', novedad: 'Tres horas y una carta nueva, el Retraso.'),
  4: (titulo: 'Se va la luz', novedad: 'Cuatro horas y una carta nueva, el Apagón.'),
  5: (titulo: 'La quinta silla', novedad: 'Elsa se une a la cena. Cinco hilos y tres cartas.'),
};

/// Modo asesino.
const golpes = <int, Capitulo>{
  11: (titulo: 'Tu primer veneno', novedad: 'Tres invitados. Uno de ellos eres tú.'),
  12: (titulo: 'Alguien sospecha', novedad: 'Con cuatro invitados tendrás que averiguar quién te miente.'),
  13: (titulo: 'A oscuras', novedad: 'Cuatro horas y una carta nueva, el Apagón.'),
  14: (titulo: 'Mesa completa', novedad: 'Cinco invitados y tres cartas para un solo culpable.'),
};

const consejosGolpe = {
  0: 'Tu veneno es lento y hace efecto a las doce. Usa las dos cartas para quedarte a solas con tu víctima y para que, a otra hora, también lo haga quien sospecha de ti.',
  1: 'Tu hilo ya está dibujado. Averigua dónde estuvieron los demás: tu víctima dice la verdad y quien sospecha de ti miente.',
};

/// Consejos de los tres primeros casos.
const consejos = {
  0: 'Clara va a envenenar a Ana en la sala roja, donde nadie las ve. Arrastra el Cerrojo a una sala para que haya un testigo.',
  1: 'Falta el hilo de Clara. Pasa el dedo por el tablero para dibujar dónde estuvo cada hora.',
  2: 'Dibuja los tres hilos. Si las pistas encajan y solo miente una persona, has descubierto el crimen.',
};

/// moviles[asesino][victima]
const moviles = [
  ['', 'Bruno hizo desaparecer su orquídea premiada. Nunca volvió a aparecer.', 'Clara la mató en su última novela. Con una maceta.', 'Darío sirvió sus rosas en ensalada.', 'Elsa predijo que sus tulipanes morirían. Y los regó con lejía para acertar.'],
  ['Ana gritó dónde estaba la carta en plena función.', '', 'Clara publicó el secreto de todos sus trucos. En la página 12.', 'Darío guisó al conejo de la chistera.', 'Elsa adivinaba sus trucos en voz alta, antes de hacerlos.'],
  ['Ana usó su manuscrito para envolver ramos.', 'Bruno serró por la mitad su único borrador.', '', 'Darío le contó el final de su propio libro.', 'Elsa le adelantó las críticas. Eran malas y eran ciertas.'],
  ['Ana dijo que su sopa sabía a jarrón.', 'Bruno sacó una paloma de su suflé. Se hundió.', 'Clara le puso una estrella. De cinco no, de mil.', '', 'Elsa vio el futuro de su restaurante y pidió pizza.'],
  ['Ana puso crisantemos en su bola de cristal.', 'Bruno le cambió la bola de cristal por una de discoteca.', 'Clara la convirtió en personaje. Secundario.', 'Darío se bebió los posos del té. Con el futuro dentro.', ''],
];

/// agravios[tú][tu víctima]
const agravios = [
  ['', 'Bruno hizo desaparecer tu orquídea premiada. Aún la buscas.', 'Clara te mató en su última novela. Con una maceta.', 'Darío sirvió tus rosas en ensalada. Con vinagreta.', 'Elsa predijo que tus tulipanes morirían. Y los regó con lejía para acertar.'],
  ['Ana gritó dónde tenías la carta en plena función.', '', 'Clara publicó el secreto de todos tus trucos. En la página 12.', 'Darío guisó al conejo de tu chistera. Repetiste.', 'Elsa adivinaba tus trucos en voz alta, antes de que los hicieras.'],
  ['Ana usó tu manuscrito para envolver ramos.', 'Bruno serró por la mitad tu único borrador.', '', 'Darío te contó el final de tu propio libro.', 'Elsa te adelantó las críticas. Eran malas y eran ciertas.'],
  ['Ana dijo que tu sopa sabía a jarrón.', 'Bruno sacó una paloma de tu suflé. Se hundió.', 'Clara te puso una estrella. De cinco no, de mil.', '', 'Elsa vio el futuro de tu restaurante y pidió pizza.'],
  ['Ana puso crisantemos en tu bola de cristal.', 'Bruno te cambió la bola de cristal por una de discoteca.', 'Clara te convirtió en personaje. Secundario.', 'Darío se bebió los posos de tu té. Con el futuro dentro.', ''],
];

String testigos(List<String> quienes) => quienes.length == 1
    ? '${quienes.single} lo vio todo.'
    : '${quienes.sublist(0, quienes.length - 1).join(', ')} y ${quienes.last} lo vieron todo.';
