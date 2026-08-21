import { ContractError, validateTutorResponse } from './contracts.mjs';

function replaceFirst(text, original, replacement) {
  const index = text.toLowerCase().indexOf(original.toLowerCase());
  return index < 0 ? text : `${text.slice(0, index)}${replacement}${text.slice(index + original.length)}`;
}

function mockTutor(input) {
  let naturalVersion = input.text;
  const corrections = [];
  const rules = [
    ['I am agree', 'I agree', 'grammar', 'После agree глагол be не нужен.', 'agree_without_be'],
    ['I have went', 'I have gone', 'grammar', 'После have нужна третья форма глагола: gone.', 'present_perfect_participle'],
    ['He go', 'He goes', 'grammar', 'В Present Simple после he/she/it добавляется -s.', 'third_person_s'],
    ['depend from', 'depend on', 'lexical', 'В английском используется сочетание depend on.', 'depend_on'],
  ];
  const errorTags = [];
  for (const [original, replacement, type, explanation, tag] of rules) {
    if (input.text.toLowerCase().includes(original.toLowerCase()) && corrections.length < 4) {
      corrections.push({ type, original, replacement, explanation });
      errorTags.push(tag);
      naturalVersion = replaceFirst(naturalVersion, original, replacement);
    }
  }
  const noIssues = corrections.length === 0;
  return validateTutorResponse({
    answer: noIssues
      ? 'Мысль понятна. Теперь попробуйте выразить её ещё раз с одной дополнительной деталью.'
      : 'Хорошая попытка. Сначала исправим самые важные места, затем используем фразу ещё раз.',
    corrections,
    naturalVersion,
    meaningIssue: null,
    newPhrases: input.mode === 'explain' ? ['a useful way to put it'] : [],
    errorTags,
    nextTask: 'Напишите одно новое предложение на ту же тему, используя исправленную конструкцию.',
    difficultyDelta: noIssues ? 1 : 0,
    safetyFlags: ['demo_provider'],
  });
}

async function readLimited(response, maximumBytes = 131_072) {
  const length = Number(response.headers.get('content-length') ?? 0);
  if (length > maximumBytes) throw new ContractError('ai_response_too_large', 'AI response exceeded the size limit');
  const text = await response.text();
  if (Buffer.byteLength(text) > maximumBytes) throw new ContractError('ai_response_too_large', 'AI response exceeded the size limit');
  return text;
}

export function createProvider(config) {
  if (config.aiProvider === 'mock') {
    return { name: 'mock', async tutor(input) { return mockTutor(input); } };
  }
  return {
    name: 'http',
    async tutor(input) {
      const response = await fetch(config.aiBaseUrl, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${config.aiApiKey}`,
          'content-type': 'application/json',
          accept: 'application/json',
        },
        body: JSON.stringify({
          schemaVersion: 1,
          task: { type: 'english_tutor_turn', mode: input.mode, responseLocale: input.locale },
          learnerContent: { text: input.text, recentContext: input.recentContext },
          policy: { maximumCorrections: 4, defaultEnglish: 'American', externalTools: false },
        }),
        signal: AbortSignal.timeout(15_000),
      });
      if (!response.ok) throw new ContractError('ai_unavailable', 'The tutor is temporarily unavailable');
      let parsed;
      try { parsed = JSON.parse(await readLimited(response)); } catch (error) {
        if (error instanceof ContractError) throw error;
        throw new ContractError('invalid_ai_response', 'The tutor returned an invalid response');
      }
      return validateTutorResponse(parsed);
    },
  };
}

