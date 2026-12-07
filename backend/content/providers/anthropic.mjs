import { OUTPUT_SCHEMA } from '../schema.mjs';
import { SYSTEM_PROMPT, WEEKLY_SYSTEM_PROMPT, userPrompt, weeklyUserPrompt } from '../prompt.mjs';

export const DEFAULT_MODEL = process.env.BHAKTI_MODEL ?? 'claude-opus-5-5';

/**
 * Drafts forecasts with Claude. `client` is an `@anthropic-ai/sdk` client
 * (created lazily from the environment when omitted; credentials come from
 * `ant auth login` or ANTHROPIC_API_KEY). Injectable for tests.
 */
export function anthropicProvider({ client, model = DEFAULT_MODEL } = {}) {
  let sdk = client;
  return {
    name: `anthropic:${model}`,
    generate: (facts) => draft(SYSTEM_PROMPT, userPrompt(facts)),
    generateWeekly: (facts) => draft(WEEKLY_SYSTEM_PROMPT, weeklyUserPrompt(facts)),
  };

  async function draft(system, user) {
    if (!sdk) {
      const { default: Anthropic } = await import('@anthropic-ai/sdk');
      sdk = new Anthropic();
    }
    const response = await sdk.beta.messages.create({
      model,
      max_tokens: 8000,
      // Server-side refusal fallback: if a safety classifier declines, the
      // API retries on a fallback model inside the same call.
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      system,
      messages: [{ role: 'user', content: user }],
      output_config: {
        effort: 'medium',
        format: { type: 'json_schema', schema: OUTPUT_SCHEMA },
      },
    });
    if (response.stop_reason === 'refusal') {
      throw new Error(`model refused (${response.stop_details?.category ?? 'unknown'})`);
    }
    if (response.stop_reason === 'max_tokens') throw new Error('response truncated');
    const text = response.content.filter((b) => b.type === 'text').map((b) => b.text).join('');
    return JSON.parse(text);
  }
}
