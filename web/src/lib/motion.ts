/** AOS entrance animations on every page. Elements stay visible without JavaScript. */
import AOS from 'aos';
import 'aos/dist/aos.css';

export function startMotion(): void {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  for (const el of document.querySelectorAll('main .h1, main .card, main .hero, main .banner, main .tip')) {
    // Nested blocks ride along with their parent; sticky side columns are left alone.
    if (!el.parentElement?.closest('[data-aos], aside')) el.setAttribute('data-aos', 'fade-up');
  }
  AOS.init({ once: true, duration: 450, offset: 24, easing: 'ease-out-cubic' });
}
