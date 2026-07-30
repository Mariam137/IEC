const axios = require('axios');

const OPENROUTER_URL = 'https://openrouter.ai/api/v1/chat/completions';

/**
 * Calls OpenRouter with a prompt and returns parsed JSON.
 * @param {object} params
 * @param {string} [params.model] - e.g. 'moonshotai/kimi-k3' or 'openai/gpt-4o-mini'
 * @param {string} params.systemPrompt
 * @param {Array|string} params.userContent - string or array of content blocks
 * @returns {Promise<object>} Parsed JSON
 */
async function callOpenRouter({ model = 'moonshotai/kimi-k3', systemPrompt, userContent }) {
  const apiKey = process.env.OPENROUTER_API_KEY;
  if (!apiKey) {
    throw new Error('OPENROUTER_API_KEY is not configured in backend/.env');
  }

  const messages = [
    { role: 'system', content: systemPrompt },
  ];

  if (typeof userContent === 'string') {
    messages.push({ role: 'user', content: userContent });
  } else if (Array.isArray(userContent)) {
    messages.push({ role: 'user', content: userContent });
  }

  const response = await axios.post(
    OPENROUTER_URL,
    {
      model,
      messages,
      response_format: { type: 'json_object' },
      temperature: 0.3,
      max_tokens: 2000,
    },
    {
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'http://localhost:3000',
        'X-Title': 'StageLoop',
      },
      timeout: 80000,
    },
  );

  const content = response.data?.choices?.[0]?.message?.content;
  if (!content) {
    throw new Error('Empty response from OpenRouter');
  }

  try {
    return JSON.parse(content);
  } catch (err) {
    const match = content.match(/```json\s*([\s\S]*?)\s*```/);
    if (match) {
      return JSON.parse(match[1]);
    }
    throw new Error('Failed to parse OpenRouter response as JSON');
  }
}

/**
 * Legacy support wrappers
 */
async function callOpenRouterText(systemPrompt, userMessage) {
  return callOpenRouter({ model: 'moonshotai/kimi-k3', systemPrompt, userContent: userMessage });
}

async function callOpenRouterImage(systemPrompt, imageBase64, mimeType) {
  return callOpenRouter({
    model: 'openai/gpt-4o-mini',
    systemPrompt,
    userContent: [
      {
        type: 'image_url',
        image_url: { url: `data:${mimeType};base64,${imageBase64}` },
      },
      { type: 'text', text: 'Analyze this image and extract the requested information.' },
    ],
  });
}

module.exports = { callOpenRouter, callOpenRouterText, callOpenRouterImage };