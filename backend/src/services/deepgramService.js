const { DeepgramClient } = require('@deepgram/sdk');
const fs = require('fs');

// Initialize Deepgram client
const deepgram = new DeepgramClient(process.env.DEEPGRAM_API_KEY);

/**
 * Transcribes audio using Deepgram API
 * @param {string} filePath - Path to the audio file
 * @param {string} languageMode - Language mode ('english' or 'arabic')
 * @returns {Object} Normalized transcription result
 */
const transcribeAudio = async (filePath, languageMode) => {
  try {
    // Determine model and language based on language mode
    let model, language;
    if (languageMode === 'arabic') {
      model = 'nova-3';
      language = 'ar-AE';
    } else { // default to english
      model = 'nova-3';
      language = 'en';
    }

    // Read the file
    const fileBuffer = fs.readFileSync(filePath);

    // Call Deepgram API
    const response = await deepgram.listen.prerecorded.v('1').transcribeFile(
      fileBuffer,
      {
        model: model,
        language: language,
        smart_format: true,
        punctuate: true,
        utterances: true,
        paragraphs: true,
        diarize: false,
        detect_language: false,
        keywords: [],
        utterance_split: 0.9,
        word_boost: [],
        filler_words: false,
        profanity_filter: false,
        redact: [],
        extra: [],
        callback: '',
        tier: 'enhanced',
        search: [],
        replace: [],
        tag: []
      },
      {
        contentType: 'audio/mp4' // This will be overridden by the actual file type
      }
    );

    if (!response || !response.result || !response.result.results) {
      throw new Error('Invalid response from Deepgram API');
    }

    const results = response.result.results;
    const channels = results.channels || [];
    
    if (channels.length === 0) {
      throw new Error('No transcription results received from Deepgram API');
    }

    // Extract transcript from the first channel
    const channel = channels[0];
    const alternatives = channel.alternatives || [];
    
    if (alternatives.length === 0) {
      throw new Error('No transcription alternatives received from Deepgram API');
    }

    const alternative = alternatives[0];
    const fullText = alternative.transcript || '';
    
    // Process words for confidence analysis
    let words = [];
    if (alternative.words) {
      words = alternative.words.map(word => ({
        word: word.word,
        startSeconds: word.start,
        endSeconds: word.end,
        confidence: word.confidence || null
      }));
    }

    // Check for reliable speech based on confidence and word count
    const MIN_RELIABLE_WORDS = 2;
    const CONFIDENCE_THRESHOLD = 0.65; // Application-level threshold
    
    // Filter words with confidence above threshold
    const reliableWords = words.filter(word => 
      word.confidence !== null && word.confidence >= CONFIDENCE_THRESHOLD
    );
    
    // Calculate average confidence if there are words
    let avgConfidence = 0;
    if (words.length > 0) {
      const totalConfidence = words.reduce((sum, word) => sum + (word.confidence || 0), 0);
      avgConfidence = totalConfidence / words.length;
    }
    
    // Determine if we have reliable speech
    const hasReliableSpeech = (
      fullText.trim() !== '' && 
      words.length > 0 && 
      reliableWords.length >= MIN_RELIABLE_WORDS && 
      avgConfidence >= CONFIDENCE_THRESHOLD
    );
    
    // If no reliable speech detected, return specific error
    if (!hasReliableSpeech) {
      return {
        success: false,
        code: 'NO_SPEECH',
        message: 'No reliable speech was detected.',
        fullText: ''
      };
    }

    // Calculate duration
    let durationSeconds = 0;
    if (results.channels && results.channels[0]?.alternatives?.[0]?.paragraphs?.paragraphs?.length > 0) {
      const paragraphs = results.channels[0].alternatives[0].paragraphs.paragraphs;
      if (paragraphs.length > 0) {
        const lastParagraph = paragraphs[paragraphs.length - 1];
        durationSeconds = lastParagraph.end;
      }
    } else if (alternative.words && alternative.words.length > 0) {
      const lastWord = alternative.words[alternative.words.length - 1];
      durationSeconds = lastWord.end || 0;
    }

    // Process segments (paragraphs)
    let segments = [];
    if (alternative.paragraphs && alternative.paragraphs.paragraphs) {
      segments = alternative.paragraphs.paragraphs.map(paragraph => ({
        startSeconds: paragraph.start,
        endSeconds: paragraph.end,
        text: paragraph.sentences.map(sentence => sentence.text).join(' '),
        confidence: paragraph.confidence || null
      }));
    } else {
      // Fallback to creating segments from words if no paragraphs
      const words = alternative.words || [];
      if (words.length > 0) {
        // Group words into segments of approximately 5-10 seconds
        let currentSegment = null;
        for (const word of words) {
          if (!currentSegment) {
            currentSegment = {
              startSeconds: word.start,
              endSeconds: word.end,
              text: word.word,
              confidence: word.confidence || null
            };
          } else if (word.end - currentSegment.startSeconds <= 10) { // 10 second segments
            currentSegment.endSeconds = word.end;
            currentSegment.text += ' ' + word.word;
            if (currentSegment.confidence !== null && word.confidence !== null) {
              currentSegment.confidence = (currentSegment.confidence + word.confidence) / 2;
            }
          } else {
            segments.push(currentSegment);
            currentSegment = {
              startSeconds: word.start,
              endSeconds: word.end,
              text: word.word,
              confidence: word.confidence || null
            };
          }
        }
        if (currentSegment) {
          segments.push(currentSegment);
        }
      }
    }

    // Process words
    let processedWords = [];
    if (alternative.words) {
      processedWords = alternative.words.map(word => ({
        word: word.word,
        startSeconds: word.start,
        endSeconds: word.end,
        confidence: word.confidence || null
      }));
    }


    return {
      success: true,
      languageMode: languageMode,
      fullText: fullText,
      durationSeconds: durationSeconds,
      segments: segments,
      words: processedWords
    };
  } catch (error) {
    // Handle specific Deepgram errors
    if (error.message.includes('Authentication failed')) {
      throw new Error('Deepgram authentication failed. Please check your API key.');
    } else if (error.message.includes('Rate limit')) {
      throw new Error('Deepgram rate limit exceeded. Please try again later.');
    } else if (error.message.includes('400') || error.message.includes('Bad Request')) {
      throw new Error('Invalid request to Deepgram API. Please check your file format.');
    } else {
      throw error;
    }
  }
};

module.exports = {
  transcribeAudio
};