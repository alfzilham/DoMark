export type Pair = [string, string];
type Group = 'start' | 'convert' | 'formats' | 'results' | 'limits' | 'settings';
export type ScreenKey = 'onboarding' | 'home' | 'confirm' | 'progress' | 'result' | 'preview' | 'history' | 'merge' | 'editor' | 'settings' | 'empty' | 'error';

export interface Dict {
  htmlLang: string;
  numberLocale: string;
  meta: {
    landingTitle: string;
    landingDescription: string;
  };
  common: {
    skip: string;
    download: string;
    docs: string;
    downloadNav: string;
    changelog: string;
    demo: string;
    privacy: string;
    terms: string;
    mainNav: string;
    openMenu: string;
    theme: string;
    language: string;
    onThisPage: string;
    home: string;
  };
  footer: {
    blurb: string;
    app: string;
    help: string;
    contact: string;
    uiDemo: string;
    contactNote: string;
  };
  landing: {
    badge: string;
    title: string;
    lede: string;
    demoButton: string;
    androidMin: string;
    noRelease: string;
    released: string;
    phoneLabel: string;
    toc: {
      how: string;
      formats: string;
      privacy: string;
      limits: string;
      faq: string;
    };
    tipTitle: string;
    tipText: string;
    specimen: {
      caption: string;
      source: string;
      result: string;
      title: string;
      before: string;
      strong: string;
      after: string;
      section: string;
      colA: string;
      colB: string;
      a: string;
      b: string;
    };
    steps: Pair[];
    formats: {
      DOCX: string;
      PPTX: string;
      XLSX: string;
      CSV: string;
      PDF: string;
    };
    formatsNote: string;
    privacyTitle: string;
    privacyPoints: string[];
    filesPerDay: string;
    maxSize: string;
    limitsText: string;
    faq: Pair[];
    ctaTitle: string;
    ctaText: string;
  };
  download: {
    title: string;
    description: string;
    lede: string;
    pending: string;
    install: string;
    details: string;
    verify: string;
    verifyText: string;
    steps: Pair[];
    fields: {
      version: string;
      releasedAt: string;
      size: string;
      sha256: string;
      cert: string;
    };
    placeholders: {
      version: string;
      releasedAt: string;
      size: string;
      sha256: string;
      cert: string;
    };
    windows: string;
    unix: string;
    certTool: string;
  };
  docs: {
    title: string;
    description: string;
    lede: string;
    search: string;
    searchShort: string;
    menu: string;
    breadcrumb: string;
    prev: string;
    next: string;
    groups: Record<Group, string>;
  };
  search: {
    title: string;
    prompt: string;
    none: string;
    count: string;
    emptyTitle: string;
    emptyText: string;
    all: string;
    contact: string;
    error: string;
    noscript: string;
  };
  changelog: {
    title: string;
    description: string;
    note: string;
    unreleased: string;
    next: string;
  };
  legal: {
    effective: string;
    onPublication: string;
    toc: string;
  };
  errors: {
    notFoundTitle: string;
    notFoundText: string;
    serverTitle: string;
    serverText: string;
    openDocs: string;
    reload: string;
  };
  demo: {
    title: string;
    badge: string;
    description: string;
    note: string;
    pick: string;
    frame: string;
    screens: Record<ScreenKey, string>;
  };
}
