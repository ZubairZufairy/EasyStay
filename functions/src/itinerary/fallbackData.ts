import { SanitizedItineraryInput } from './promptBuilder';

export interface ItineraryDay {
  day: number;
  title: string;
  activities: string[];
}

export interface ItineraryResponse {
  destination: string;
  days: ItineraryDay[];
  fromFallback: boolean;
}

const SPAOH_TEMPLATES: ItineraryDay[] = [
  {
    day: 1,
    title: 'Spaoh Town & Local Heritage',
    activities: [
      'Check in at your homestay and take an evening walk around Spaoh bazaar.',
      'Sample Sarawak laksa, kolo mee, and local kopi at a neighbourhood kopitiam.',
      'Rest early for morning market and river-area stops.',
    ],
  },
  {
    day: 2,
    title: 'Agro-Stops & Betong Division Detour',
    activities: [
      'Morning visit to local pepper/fruit stalls and community craft spots.',
      'Midday lunch featuring regional Sarawak dishes and seasonal tropical fruit.',
      'Return to the homestay before dusk to review next-day bookings or transit.',
    ],
  },
  {
    day: 3,
    title: 'Slow Morning & Departure',
    activities: [
      'Breakfast near the homestay and pick up dry snacks/packaged local goods.',
      'Confirm checkout details and transfer timing.',
    ],
  },
];

export function buildSpaohFallback(input: SanitizedItineraryInput): ItineraryResponse {
  const days: ItineraryDay[] = [];
  for (let i = 0; i < input.days; i++) {
    const template = SPAOH_TEMPLATES[i % SPAOH_TEMPLATES.length];
    days.push({
      day: i + 1,
      title: i === 0 && input.destination !== 'Spaoh, Sarawak'
        ? `${input.destination} · ${template.title}`
        : template.title,
      activities: [...template.activities],
    });
  }

  return {
    destination: input.destination,
    days,
    fromFallback: true,
  };
}