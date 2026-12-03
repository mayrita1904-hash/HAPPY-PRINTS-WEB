/* Banner de temporada: muestra un banner especial entre dos fechas y después
   regresa solo al banner normal (el que está en el HTML). Para una temporada
   nueva, cambiar la imagen y las fechas aquí. Se carga justo después del
   <img class="hero-banner"> para hacer el cambio antes de que se pinte. */
(function () {
  const TEMPORADA = {
    img: 'hero-banner-navidad.webp',
    alt: 'Happy Prints — Felices fiestas. Welcome to this happy place',
    hasta: new Date(2027, 0, 14) // 14 de enero de 2027, 00:00 hora local: ese día ya vuelve el normal
  };
  if (new Date() >= TEMPORADA.hasta) return;
  document.querySelectorAll('img.hero-banner').forEach(function (img) {
    img.src = img.getAttribute('src').replace(/hero-banner\.webp$/, TEMPORADA.img);
    img.alt = TEMPORADA.alt;
  });
})();
