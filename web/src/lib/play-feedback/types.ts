export type PlayReview = {
  id: string;
  authorName: string;
  starRating: 1 | 2 | 3 | 4 | 5;
  text: string;
  reviewDate: string;
};

export type PlayFeedbackSnapshot = {
  fetchedAt: string;
  averageRating: number | null;
  reviews: PlayReview[];
};
