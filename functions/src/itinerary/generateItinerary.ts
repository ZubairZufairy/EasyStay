import { HttpsError, onCall } from 'firebase-functions/v2/https';
import {
  buildItineraryPrompt,
  ItineraryInput,
  sanitizeItineraryInput,
} from './promptBuilder';
import { buildSpaohFallback, ItineraryResponse } from './fallbackData';

export const generateItinerary = onCall(
  { region: 'us-central1', cors: true },
  async (request): Promise<ItineraryResponse> => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Sign in before generating an itinerary.');
    }

    const raw = (request.data ?? {}) as ItineraryInput;
    const sanitized = sanitizeItineraryInput(raw);
    const apiKey = process.env.GEMINI_API_KEY?.trim();

    if (!apiKey) {
      return buildSpaohFallback(sanitized);
    }

    const prompt = buildItineraryPrompt(sanitized);

    try {
      const response = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(apiKey)}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            contents: [{ role: 'user', parts: [{ text: prompt }] }],
            generationConfig: { responseMimeType: 'application/json' },
          }),
        }
      );

      if (!response.ok) {
        return buildSpaohFallback(sanitized);
      }

      const payload = (await response.json()) as {
        candidates?: Array<{
          content?: { parts?: Array<{ text?: string }> };
        }>;
      };
      const rawText = payload.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!rawText) {
        return buildSpaohFallback(sanitized);
      }

      const parsed = JSON.parse(rawText) as { days?: ItineraryResponse['days'] };
      if (!Array.isArray(parsed.days) || parsed.days.length === 0) {
        return buildSpaohFallback(sanitized);
      }

      return {
        destination: sanitized.destination,
        days: parsed.days,
        fromFallback: false,
      };
    } catch {
      return buildSpaohFallback(sanitized);
    }
  }
);