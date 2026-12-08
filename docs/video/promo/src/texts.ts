export type Lang = 'es' | 'en';

/** Textos del video por idioma. Los clips en inglés viven en public/en/ (grabados con la app en inglés). */
export const TEXT = {
  es: {
    introTitle: '¿Cuántos días llevas?', introSub: 'Construye hábitos, rayita por rayita',
    markTitle: 'Márcalo con un toque', markSub: 'y mira crecer tu racha',
    calTitle: 'Tus rachas y tu calendario', calSub: 'siempre a la vista',
    createTitle: 'Crea hábitos a tu medida', createSub: 'nombre, color e ícono',
    viewsTitle: 'Elige cómo verlos', viewsSub: 'tarjetas, anchas o en lista',
    outroSub: 'Hábitos día a día', outroCta: 'Gratis en Google Play',
  },
  en: {
    introTitle: "What's your streak?", introSub: 'Build habits, one tally at a time',
    markTitle: 'Check it off with one tap', markSub: 'and watch your streak grow',
    calTitle: 'Your streaks and calendar', calSub: 'always in view',
    createTitle: 'Build habits your way', createSub: 'name, color and icon',
    viewsTitle: 'Choose how to see them', viewsSub: 'cards, wide or list',
    outroSub: 'Habits, day by day', outroCta: 'Free on Google Play',
  },
} as const;

export const clipSrc = (lang: Lang, name: string) => (lang === 'en' ? `en/${name}` : name);
