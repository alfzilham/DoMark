import { Star } from 'lucide-react';
import type { PlayFeedbackSnapshot } from '@/lib/play-feedback/types';

export function PlayRating({ snapshot, label }: { snapshot: PlayFeedbackSnapshot | null; label: string }) {
  if (!snapshot || snapshot.averageRating === null || !Number.isFinite(snapshot.averageRating)) return null;
  return (
    <a className="rating-link" href="#testimonials" aria-label={label}>
      <Star aria-hidden="true" size={18} fill="currentColor" />
      <span>{snapshot.averageRating.toFixed(1)}</span>
    </a>
  );
}

export function PlayTestimonials({ snapshot, labels }: {
  snapshot: PlayFeedbackSnapshot | null;
  labels: { title: string; source: string };
}) {
  const reviews = snapshot?.reviews.filter((review) => review.text.trim().length > 0).slice(0, 10) ?? [];
  if (reviews.length === 0) return null;
  return (
    <section className="content-section page-width testimonials-section" id="testimonials">
      <p className="eyebrow">{labels.source}</p>
      <h2>{labels.title}</h2>
      <div className="testimonial-grid">
        {reviews.map((review) => (
          <article className="testimonial-card" key={review.id}>
            <p className="testimonial-stars" aria-label={`${review.starRating} / 5`}>
              {Array.from({ length: review.starRating }, (_, index) => (
                <Star aria-hidden="true" fill="currentColor" key={index} size={14} />
              ))}
            </p>
            <blockquote>{review.text}</blockquote>
            <p className="testimonial-author">{review.authorName}</p>
            <time dateTime={review.reviewDate}>{review.reviewDate}</time>
          </article>
        ))}
      </div>
    </section>
  );
}
