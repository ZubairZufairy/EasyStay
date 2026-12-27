export interface ItineraryInput {
  destination?: string;
  days?: number;
  interests?: string[];
  notes?: string;
  travelerName?: string;
  email?: string;
  phone?: string;
}

export interface SanitizedItineraryInput {
  destination: string;
  days: number;
  interests: string[];
  notes: string;
}

const EMAIL_REGEX = /\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/gi;
const PHONE_REGEX = /(\+?\d[\d\s\-().]{6,}\d)/g;
const MYKAD_REGEX = /\b\d{6}-?\d{2}-?\d{4}\b/g;
const URL_REGEX = /https?:\/\/\S+/gi;

export function stripPii(text: string): string {
  return text
    .replace(EMAIL_REGEX, '[REDACTED_EMAIL]')
    .replace(PHONE_REGEX, '[REDACTED_PHONE]')
    .replace(MYKAD_REGEX, '[REDACTED_ID]')
    .replace(URL_REGEX, '[REDACTED_URL]')
    .replace(/\s+/g, ' ')
    .trim();
}

export function sanitizeItineraryInput(raw: ItineraryInput): SanitizedItineraryInput {
  const days = Math.min(Math.max(Number(raw.days) || 2, 1), 7);
  const destination = stripPii(String(raw.destination || 'Spaoh, Sarawak')).slice(0, 80);
  const interests = Array.isArray(raw.interests)
    ? raw.interests
        .map((item) => stripPii(String(item)).slice(0, 40))
        .filter(Boolean)
        .slice(0, 6)
    : ['local food', 'heritage', 'nature'];
  const notes = stripPii(String(raw.notes || '')).slice(0, 300);

  return { destination, days, interests, notes };
}

export function buildItineraryPrompt(input: SanitizedItineraryInput): string {
  return [
    'Create a concise Sarawak homestay itinerary in JSON with shape {"days":[{"day":1,"title":"","activities":[""]}]}.',
    'Focus on practical local stops around Spaoh and Betong division, plus optional Homestay Sri Damai context if requested.',
    `Destination: ${input.destination}`,
    `Days: ${input.days}`,
    `Interests: ${input.interests.join(', ')}`,
    input.notes ? `Notes: ${input.notes}` : '',
  ]
    .filter(Boolean)
    .join('\n');
}