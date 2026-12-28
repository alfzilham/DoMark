/**
 * Motion on every page: Lenis smooth scroll, AOS entrances, a FAQ that opens and closes
 * smoothly and a placeholder on images still loading. Everything is added by script, so all
 * content is there without JavaScript, and nothing moves for people who ask for less motion.
 */
import AOS from 'aos';
import Lenis from 'lenis';
import 'aos/dist/aos.css';
import 'lenis/dist/lenis.css';

/** Wrappers whose children enter one by one. Anything else, a card included, enters whole. */
const CONTAINERS =
  '.wrap, .stack, .layout, .body, .cols, .groups, .formats, .plans, .faq, .stage, .prose, .pager, .inner, article, aside, section, ol, ul';

function reveal(parent: Element): void {
  let n = 0;
  for (const el of parent.children) {
    if (el.matches('script, style, template, dialog, noscript, br')) continue;
    if (!el.matches('.card') && el.matches(CONTAINERS) && el.children.length) reveal(el);
    else {
      el.setAttribute('data-aos', 'fade-up');
      el.setAttribute('data-aos-delay', String((n++ % 4) * 100));
    }
  }
}

function imageSkeletons(): void {
  for (const img of document.images) {
    if (img.complete) continue;
    img.classList.add('img-loading');
    const done = () => img.classList.remove('img-loading');
    img.addEventListener('load', done, { once: true });
    img.addEventListener('error', done, { once: true });
  }
}

/** Animates a <details> both ways. Keyboard activation of the summary arrives as a click. */
function smoothDetails(details: HTMLDetailsElement): void {
  const summary = details.querySelector('summary');
  if (!summary) return;
  let running: Animation | undefined;
  summary.addEventListener('click', (event) => {
    event.preventDefault();
    const from = details.offsetHeight;
    const opening = !details.open || details.hasAttribute('data-closing');
    running?.cancel();
    details.toggleAttribute('data-closing', !opening);
    if (opening) details.open = true;
    const border = details.offsetHeight - details.clientHeight;
    const to = opening ? details.offsetHeight : summary.offsetHeight + border;
    details.style.overflow = 'hidden';
    running = details.animate({ height: [`${from}px`, `${to}px`] }, { duration: 420, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
    running.onfinish = () => {
      if (!opening) details.open = false;
      details.removeAttribute('data-closing');
      details.style.overflow = '';
      AOS.refresh();
    };
  });
}

export function startMotion(): void {
  imageSkeletons();
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  new Lenis({ autoRaf: true, anchors: true, allowNestedScroll: true });
  for (const root of document.querySelectorAll('main, footer')) reveal(root);
  AOS.init({ once: true, duration: 900, offset: 20, easing: 'ease-out-cubic' });
  document.querySelectorAll<HTMLDetailsElement>('.faq details').forEach(smoothDetails);
}
