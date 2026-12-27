import { onCall, HttpsError } from "firebase-functions/https";
import { defineSecret } from "firebase-functions/params";
import { logger } from "firebase-functions";

const geminiApiKey = defineSecret("GEMINI_API_KEY");

type Pace = "relaxed" | "balanced" | "active";

interface SanitizedPreferences {
  days: number;
  pace: Pace;
  interests: string[];
  familyFriendly: boolean;
  destination: string;
}

interface ItineraryDayDto {
  dayNumber: number;
  title: string;
  activities: string[];
  notes: string;
}

interface ItineraryResponseDto {
  destination: string;
  fromFallback: boolean;
  days: ItineraryDayDto[];
}

const ALLOWED_PACES = new Set<Pace>(["relaxed", "balanced", "active"]);
const ALLOWED_INTERESTS = new Set<string>([
  "Local food",
  "Nature",
  "Culture",
  "Photography",
]);

const APPROVED_SPOTS = [
  "Homestay Sri Damai compound & orchard walk",
  "Spaoh morning market & local Kopitiam",
  "Saribas River waterfront viewpoint",
];

const CULTURAL_NOTES = [
  "Ask host permission before photographing private residences or elders.",
  "Carry small MYR notes for rural stalls and transport.",
];

/**
 * Strips any PII or unknown keys (email, uid, phone, name, address, etc.)
 * and returns only allow-listed trip preferences.
 */
function sanitizePreferences(raw: unknown): SanitizedPreferences {
  const input =
    raw && typeof raw === "object"
      ? (raw as Record<string, unknown>)
      : ({} as Record<string, unknown>);

  const rawDays = typeof input.days === "number" ? input.days : 3;
  const days = Math.min(14, Math.max(1, Math.round(rawDays)));

  const rawPace = typeof input.pace === "string" ? input.pace : "balanced";
  const pace: Pace = ALLOWED_PACES.has(rawPace as Pace)
    ? (rawPace as Pace)
    : "balanced";

  const interests = Array.isArray(input.interests)
    ? Array.from(
        new Set(
          input.interests
            .filter((item): item is string => typeof item === "string")
            .map((item) => item.trim())
            .filter((item) => ALLOWED_INTERESTS.has(item))
        )
      ).slice(0, 6)
    : [];

  const familyFriendly =
    typeof input.familyFriendly === "boolean" ? input.familyFriendly : true;

  return {
    days,
    pace,
    interests,
    familyFriendly,
    destination: "Spaoh, Sarawak",
  };
}

function buildSpaohFallback(prefs: SanitizedPreferences): ItineraryResponseDto {
  const count = Math.min(7, Math.max(1, prefs.days));
  const days: ItineraryDayDto[] = [];

  for (let i = 1; i <= count; i++) {
    if (i === 1) {
      days.push({
        dayNumber: 1,
        title: "Arrival & Homestay Sri Damai",
        activities: [
          `Check in at ${APPROVED_SPOTS[0]}`,
          "Brief orientation with your host and village walk",
          "Local dinner in Spaoh",
        ],
        notes: CULTURAL_NOTES[0],
      });
    } else {
      const activities = [
        `Morning visit to ${APPROVED_SPOTS[1]}`,
        `Afternoon scenic stop at ${APPROVED_SPOTS[2]}`,
      ];
      if (prefs.familyFriendly) {
        activities.push("Relaxed evening rest back at the homestay");
      }
      days.push({
        dayNumber: i,
        title: `Spaoh Local Discovery (Day ${i})`,
        activities,
        notes: CULTURAL_NOTES[1],
      });
    }
  }

  return {
    destination: prefs.destination,
    fromFallback: true,
    days,
  };
}

async function callGeminiProxy(
  prefs: SanitizedPreferences,
  apiKey: string
): Promise<ItineraryResponseDto | null> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 10_000);

  try {
    const prompt = [
      `Create a ${prefs.days}-day itinerary for ${prefs.destination}.`,
      `Pace: ${prefs.pace}. Family-friendly: ${prefs.familyFriendly}.`,
      `Interests: ${prefs.interests.length ? prefs.interests.join(", ") : "general"}.`,
      `Focus on these approved local spots: ${APPROVED_SPOTS.join("; ")}.`,
      "Respond ONLY with JSON matching {\"destination\":string,\"days\":[{\"dayNumber\":number,\"title\":string,\"activities\":string[],\"notes\":string}]}.",
    ].join(" ");

    const res = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        signal: controller.signal,
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": apiKey,
        },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { responseMimeType: "application/json" },
        }),
      }
    );

    if (!res.ok) {
      logger.warn("Gemini proxy non-OK response", { status: res.status });
      return null;
    }

    const json = (await res.json()) as {
      candidates?: Array<{
        content?: { parts?: Array<{ text?: string }> };
      }>;
    };
    const rawText = json.candidates?.[0]?.content?.parts?.[0]?.text;
    if (!rawText) return null;

    const parsed = JSON.parse(rawText) as {
      destination?: unknown;
      days?: unknown;
    };
    if (!Array.isArray(parsed.days) || parsed.days.length === 0) return null;

    const days: ItineraryDayDto[] = parsed.days
      .slice(0, prefs.days)
      .map((entry, idx) => {
        const d =
          entry && typeof entry === "object"
            ? (entry as Record<string, unknown>)
            : {};
        const activities = Array.isArray(d.activities)
          ? d.activities
              .filter((a): a is string => typeof a === "string")
              .slice(0, 6)
          : [];
        return {
          dayNumber: typeof d.dayNumber === "number" ? d.dayNumber : idx + 1,
          title:
            typeof d.title === "string" && d.title.trim()
              ? d.title.trim()
              : `Spaoh Day ${idx + 1}`,
          activities:
            activities.length > 0 ? activities : [APPROVED_SPOTS[0]],
          notes: typeof d.notes === "string" ? d.notes : CULTURAL_NOTES[0],
        };
      });

    return {
      destination: prefs.destination,
      fromFallback: false,
      days,
    };
  } catch (err) {
    logger.warn("Gemini proxy error, falling back to Spaoh template", { err });
    return null;
  } finally {
    clearTimeout(timer);
  }
}

export const generateItinerary = onCall(
  {
    secrets: [geminiApiKey],
    timeoutSeconds: 30,
  },
  async (request): Promise<ItineraryResponseDto> => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Sign in required to generate an itinerary."
      );
    }

    const sanitized = sanitizePreferences(request.data);
    const key = geminiApiKey.value();

    if (!key) {
      return buildSpaohFallback(sanitized);
    }

    const aiResult = await callGeminiProxy(sanitized, key);
    return aiResult ?? buildSpaohFallback(sanitized);
  }
);