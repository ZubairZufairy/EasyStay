"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.generateItinerary = void 0;
const https_1 = require("firebase-functions/v2/https");
const promptBuilder_1 = require("./promptBuilder");
const fallbackData_1 = require("./fallbackData");
exports.generateItinerary = (0, https_1.onCall)({ region: 'us-central1', cors: true }, async (request) => {
    if (!request.auth) {
        throw new https_1.HttpsError('unauthenticated', 'Sign in before generating an itinerary.');
    }
    const raw = (request.data ?? {});
    const sanitized = (0, promptBuilder_1.sanitizeItineraryInput)(raw);
    const apiKey = process.env.GEMINI_API_KEY?.trim();
    if (!apiKey) {
        return (0, fallbackData_1.buildSpaohFallback)(sanitized);
    }
    const prompt = (0, promptBuilder_1.buildItineraryPrompt)(sanitized);
    try {
        const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(apiKey)}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                contents: [{ role: 'user', parts: [{ text: prompt }] }],
                generationConfig: { responseMimeType: 'application/json' },
            }),
        });
        if (!response.ok) {
            return (0, fallbackData_1.buildSpaohFallback)(sanitized);
        }
        const payload = (await response.json());
        const rawText = payload.candidates?.[0]?.content?.parts?.[0]?.text;
        if (!rawText) {
            return (0, fallbackData_1.buildSpaohFallback)(sanitized);
        }
        const parsed = JSON.parse(rawText);
        if (!Array.isArray(parsed.days) || parsed.days.length === 0) {
            return (0, fallbackData_1.buildSpaohFallback)(sanitized);
        }
        return {
            destination: sanitized.destination,
            days: parsed.days,
            fromFallback: false,
        };
    }
    catch {
        return (0, fallbackData_1.buildSpaohFallback)(sanitized);
    }
});
//# sourceMappingURL=generateItinerary.js.map