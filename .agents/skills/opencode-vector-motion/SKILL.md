---
name: opencode-vector-motion
description: Guía para implementar animaciones vectoriales y por fotogramas en crav-chicken-mobile, incluidas animaciones SVG para Flutter y web, sprites, interacciones con desplazamiento y accesibilidad de movimiento.
---

# OpenCode Vector & Frame Motion

Aplica esta guía a tareas de animación en crav-chicken-mobile. El proyecto usa Flutter. Reutiliza los widgets, controladores y dependencias del proyecto para animar transformaciones y opacidad. Consulta la preferencia de movimiento reducido con MediaQuery y muestra un estado estático significativo cuando corresponda. Las técnicas CSS y JavaScript siguientes aplican a implementaciones que ya usan el DOM.

## Selección de tecnología web

1. Usa CSS `@keyframes` con `transform` y `opacity` para animaciones vectoriales SVG.
2. Usa CSS `steps(N)` para reproducir secuencias de fotogramas discretos desde un sprite sheet. Ajusta el tamaño del fondo al ancho de la tira y desplázalo un ancho de fotograma por paso.
3. Usa GSAP ScrollTrigger cuando una animación deba seguir el desplazamiento o fijar una sección.
4. Usa Remotion en React cuando se requiera renderizado determinista de video fotograma a fotograma.

## SVG y accesibilidad web

Define el pivote con `transform-box: fill-box` y `transform-origin: center` al rotar o escalar partes de un SVG.

```css
.gear {
  transform-box: fill-box;
  transform-origin: center;
  animation: rotate-gear 4s linear infinite;
}

@keyframes rotate-gear {
  to { transform: rotate(360deg); }
}

@media (prefers-reduced-motion: reduce) {
  .gear { animation: none; }
}
```

Si la animación revela un trazo o contenido, deja visibles el trazo y el contenido en el estado estático. Aplica la misma preferencia de movimiento reducido a las animaciones controladas por JavaScript.
