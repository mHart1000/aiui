<template>
  <q-page class="column chat-page">
    <div
      class="toolbar-wrap"
      :class="{ 'toolbar-collapsed': !toolbarExpanded }"
      role="region"
      aria-label="Chat settings"
      tabindex="0"
    >
      <div class="toolbar-panel">
        <div class="toolbar-controls">
          <q-select
            v-model="modelCode"
            :options="modelOptions"
            label="Model"
            emit-value
            map-options
            dense
            style="max-width: 380px"
          />
          <q-select
            v-model="personaSelection"
            :options="personaOptions"
            label="Persona"
            emit-value
            map-options
            dense
            style="min-width: 220px"
            @update:model-value="updatePersonaSelection"
          />
          <q-select
            v-if="modelCode === 'custom-llama'"
            :model-value="reasoningEffort"
            :options="reasoningEffortOptions"
            :disable="savingReasoningEffort"
            label="Reasoning level"
            emit-value
            map-options
            dense
            style="min-width: 140px"
            @update:model-value="updateReasoningEffort"
          />
          <q-toggle
            v-model="useScaffolding"
            label="Scaffolding"
            @update:model-value="updateScaffoldingPreference"
            color="primary"
          />
          <q-toggle
            v-model="ragEnabled"
            label="Context"
            @update:model-value="updateRagEnabled"
            color="primary"
          />
          <div class="web-search-control">
            <div class="web-search-field web-search-mode">
              <span class="text-caption text-grey-7">Web research</span>
              <q-slider
                v-model="webSearchModeIndex"
                :min="0"
                :max="webSearchOptions.length - 1"
                :step="1"
                aria-label="Web research"
                :aria-valuetext="webSearchOptions[webSearchModeIndex].label"
                dense
              />
              <div class="web-search-level-options">
                <button
                  v-for="(option, index) in webSearchOptions"
                  :key="option.value"
                  type="button"
                  class="text-caption"
                  :class="{ 'text-primary text-weight-bold': option.value === webSearchMode }"
                  :aria-pressed="option.value === webSearchMode"
                  @click="webSearchModeIndex = index"
                >
                  {{ option.label }}
                </button>
              </div>
            </div>
            <div class="web-search-field web-search-level">
              <span class="text-caption text-grey-7">Search level</span>
              <q-slider
                v-model="webSearchLevelIndex"
                :min="0"
                :max="webSearchLevels.length - 1"
                :step="1"
                aria-label="Search level"
                :aria-valuetext="webSearchLevelLabels[webSearchLevelIndex]"
                dense
              />
              <div class="web-search-level-options">
                <button
                  v-for="(level, index) in webSearchLevels"
                  :key="level"
                  type="button"
                  class="text-caption"
                  :class="{ 'text-primary text-weight-bold': level === webSearchLevel }"
                  :aria-pressed="level === webSearchLevel"
                  @click="webSearchLevelIndex = index"
                >
                  {{ webSearchLevelLabels[index] }}
                  <q-tooltip v-if="webSearchProfiles[level]" anchor="bottom middle" self="top middle" max-width="min(440px, 95vw)">
                    <div class="text-weight-bold q-mb-xs">{{ webSearchLevelLabels[index] }} search level</div>
                    <table class="web-search-budget-table">
                      <tbody>
                        <tr v-for="(value, variable) in webSearchProfiles[level]" :key="variable">
                          <td>{{ variable }}</td>
                          <td>{{ value.toLocaleString() }}</td>
                        </tr>
                      </tbody>
                    </table>
                  </q-tooltip>
                </button>
              </div>
            </div>
            <div class="web-search-field web-search-level">
              <span class="text-caption text-grey-7">Search timing</span>
              <q-slider
                v-model="webSearchTimingIndex"
                :min="0"
                :max="webSearchTimingLevels.length - 1"
                :step="1"
                aria-label="Search timing"
                :aria-valuetext="webSearchTimingLabels[webSearchTimingIndex]"
                dense
              />
              <div class="web-search-level-options">
                <button
                  v-for="(level, index) in webSearchTimingLevels"
                  :key="level"
                  type="button"
                  class="text-caption"
                  :class="{ 'text-primary text-weight-bold': level === webSearchTiming }"
                  :aria-pressed="level === webSearchTiming"
                  @click="webSearchTimingIndex = index"
                >
                  {{ webSearchTimingLabels[index] }}
                  <q-tooltip v-if="webSearchTimingProfiles[level]" anchor="bottom middle" self="top middle">
                    Search: {{ webSearchTimingProfiles[level].search_deadline_seconds }}s · Overall retrieval: {{ webSearchTimingProfiles[level].research_deadline_seconds }}s (includes search)
                  </q-tooltip>
                </button>
              </div>
            </div>
            <q-select
              :model-value="webSearchQueryCount"
              :options="webSearchQueryOptions"
              label="Queries"
              aria-label="Maximum search queries"
              class="web-search-query-count"
              borderless
              @update:model-value="updateWebSearchQueryCount"
            >
            </q-select>
            <q-select
              v-if="webSearchMode !== 'off'"
              :model-value="webSearchTimeRange"
              :options="webSearchTimeRangeOptions"
              label="Time range"
              aria-label="Web search time range"
              class="web-search-time-range"
              emit-value
              map-options
              borderless
              @update:model-value="updateWebSearchTimeRange"
            />
            <template v-if="webSearchMode !== 'off' && webSearchTimeRange === 'custom'">
              <q-input
                :model-value="webSearchStartDate"
                type="date"
                label="Start date"
                aria-label="Web search start date"
                class="web-search-date"
                borderless
                @update:model-value="updateWebSearchDate('start', $event)"
              />
              <q-input
                :model-value="webSearchEndDate"
                type="date"
                label="End date"
                aria-label="Web search end date"
                class="web-search-date"
                borderless
                @update:model-value="updateWebSearchDate('end', $event)"
              />
            </template>
          </div>
          <q-btn
            flat
            dense
            no-caps
            icon="extension"
            :label="skillsLabel"
            @click="skillsOpen = true"
          />
          <TtsControls
            :show="voiceChatMode"
            :is-playing="ttsPlayer.isPlaying.value"
            :is-paused="ttsPlayer.isPaused.value"
            :current-voice="ttsPlayer.currentVoice.value"
            :speed="ttsPlayer.speed.value"
            :available-voices="ttsPlayer.availableVoices.value"
            @update:voice="handleTtsVoiceChange"
            @update:speed="handleTtsSpeedChange"
            @pause="ttsPlayer.pause()"
            @resume="ttsPlayer.resume()"
            @stop="ttsPlayer.stop()"
          />
          <div v-if="voiceChatMode" class="row items-center q-gutter-sm" style="min-width: 220px">
            <span class="text-caption text-grey-7">Pause</span>
            <q-slider
              v-model="endOfUtteranceMs"
              :min="1000"
              :max="10000"
              :step="500"
              color="primary"
              style="width: 160px"
            />
            <span class="text-caption text-grey-7" style="min-width: 34px">
              {{ (endOfUtteranceMs / 1000).toFixed(1) + 's' }}
            </span>
          </div>
          <div v-if="voiceChatMode" class="row items-center q-gutter-sm" style="min-width: 220px">
            <span class="text-caption text-grey-7">Timeout</span>
            <q-slider
              v-model="inactivityTimeoutSec"
              :min="5"
              :max="65"
              :step="5"
              color="primary"
              style="width: 160px"
            />
            <span class="text-caption text-grey-7" style="min-width: 34px">
              {{ inactivityTimeoutSec > 60 ? 'Off' : inactivityTimeoutSec + 's' }}
            </span>
          </div>
          <div v-if="isLlamaModel && hasMessages" class="context-usage">
            <q-circular-progress
              :value="contextUsageRatio * 100"
              size="32px"
              :thickness="0.2"
              color="primary"
              track-color="grey-3"
              show-value
              class="text-caption"
            >
              {{ Math.round(contextUsageRatio * 100) }}%
            </q-circular-progress>
            <div class="text-caption text-grey-7">
              {{ lastContextTokens.toLocaleString() }} / {{ llamaContextWindow.toLocaleString() }} tokens
            </div>
          </div>
        </div>
      </div>
    </div>

    <q-banner v-if="streamingChat.error.value" class="bg-negative text-white q-mx-md">
      <template v-slot:avatar>
        <q-icon name="error" color="white" />
      </template>
      <div class="text-body2">{{ streamingChat.error.value?.message || streamingChat.error.value }}</div>
      <template v-slot:action>
        <q-btn v-if="canRetryStreamError" flat dense label="Retry" @click="handleRetry" color="white" />
        <q-btn flat dense label="Dismiss" @click="streamingChat.dismissError()" color="white" />
      </template>
    </q-banner>

    <div v-if="!hasMessages" class="new-chat-welcome column items-center q-pa-xl">
      <video
        src="/media/15089605_960_540_24fps.mp4"
        autoplay
        loop
        muted
        playsinline
        class="q-mb-md welcome-video"
        @loadedmetadata="$event.target.playbackRate = 3"
      />
      <p class="text-subtitle1 text-grey-7 text-center" style="max-width: 500px">
        {{ newChatProjectName ? `Let's talk about ${newChatProjectName}` : "Ask me anything. I'm here to help." }}
      </p>
    </div>

    <div v-else ref="chatWindow" class="chat-window q-pa-md" @scroll.passive="onChatScroll">
      <div v-for="(msg, i) in displayMessages" :key="msg.id || i" class="q-mb-md">
        <q-expansion-item
          v-if="msg.role === 'assistant' && (msg.thinking || isActivelyStreaming(i))"
          icon="psychology"
          v-model="expandedThinking[i]"
          header-class="thinking-header"
          class="q-mb-sm"
        >
          <q-card class="thinking-content">
            <q-card-section>
              <div v-if="!msg.thinking && isActivelyStreaming(i) && streamingChat.loadingPhase.value === 'connecting'" class="text-caption text-grey-6">
                <q-spinner color="grey-6" size="16px" class="q-mr-sm" />
                Connecting to AI...
              </div>
               <pre v-else-if="isActivelyStreaming(i)" class="thinking-raw">{{ msg.thinking }}</pre>
              <div v-else v-html="formatMessage(msg.thinking || '')" @click="handleMessageContentClick"></div>
              <q-spinner v-if="isActivelyStreaming(i) && streamingChat.loadingPhase.value === 'thinking'" color="primary" size="20px" class="q-mt-sm" />
              <div v-else-if="isActivelyStreaming(i) && streamingChat.loadingPhase.value === 'responding'" class="text-caption text-grey-6 q-mt-sm">
                Planning complete
              </div>
            </q-card-section>
          </q-card>
        </q-expansion-item>

        <div :class="msg.role" class="bubble q-pa-sm q-rounded-borders">
          <div v-if="msg.images && msg.images.length" class="message-images">
            <a
              v-for="image in msg.images"
              :key="image.id || image.url"
              :href="image.url"
              target="_blank"
              rel="noopener noreferrer"
            >
              <img :src="image.url" :alt="image.filename" class="message-image" />
            </a>
          </div>
          <div v-if="msg.pdfs && msg.pdfs.length" class="message-pdfs">
            <q-chip v-for="pdf in msg.pdfs" :key="pdf.filename" icon="picture_as_pdf" color="grey-3">
              {{ pdf.filename }}
            </q-chip>
          </div>
          <div v-if="!msg.content && isActivelyStreaming(i) && streamingChat.loadingPhase.value === 'connecting'" class="loading-placeholder">
            <div class="typing-indicator">
              <span class="dot"></span>
              <span class="dot"></span>
              <span class="dot"></span>
            </div>
          </div>
          <div v-else-if="msg.role === 'user' && editingMessageIndex === i">
            <q-input
              v-model="editingContent"
              type="textarea"
              autogrow
              dense
              class="edit-message"
              :disable="isSavingEdit"
              @keydown.ctrl.enter="saveEdit"
              @keydown.meta.enter="saveEdit"
              @keydown.esc="cancelEdit"
            />
            <div class="row items-center q-mt-sm q-gutter-sm">
              <q-btn
                size="sm"
                color="primary"
                label="Save"
                :loading="isSavingEdit"
                @click="saveEdit"
              />
              <q-btn
                size="sm"
                flat
                label="Cancel"
                :disable="isSavingEdit"
                @click="cancelEdit"
              />
              <q-space />
              <q-btn
                flat
                dense
                round
                size="sm"
                color="negative"
                icon="delete"
                aria-label="Delete message"
                :disable="isSavingEdit || isDeletingMessage || !msg.id"
                @click="deletingMessageIndex = i; deleteMessageOpen = true"
              >
                <q-tooltip>Delete message and later messages</q-tooltip>
              </q-btn>
            </div>
          </div>
          <div v-else-if="msg.failed && !msg.content" class="failed-message text-negative">
            <q-icon name="error_outline" size="18px" class="q-mr-xs" />
            Failed to generate a response.
          </div>
          <template v-else-if="msg.role === 'assistant' && getPiDisplaySegments(msg)">
            <div class="pi-segments">
              <template v-for="(seg, si) in getPiDisplaySegments(msg)" :key="si">
                <div v-if="si > 0" class="pi-segment-divider">
                  <div v-for="(act, ai) in seg.activities" :key="ai" class="pi-activity text-caption text-grey-6">
                    <q-icon name="fiber_manual_record" size="12px" class="q-mr-xs" />{{ act }}
                  </div>
                </div>
                <div :class="si === getPiDisplaySegments(msg).length - 1 ? 'pi-segment-final' : 'pi-segment-mid'" v-html="formatMessage(seg.text)" @click="handleMessageContentClick" />
              </template>
            </div>
          </template>
          <div v-else v-html="msg.role === 'user' ? formatUserMessage(msg.content) : formatMessage(msg.content)" @click="handleMessageContentClick" />
          <div v-if="msg.role === 'assistant' && isActivelyStreaming(i) && streamingChat.webSearch.value" class="web-research-progress text-caption q-mt-sm">
            <q-spinner color="primary" size="16px" class="q-mr-xs" />
            {{ webResearchProgressLabel(streamingChat.webSearch.value) }}
          </div>
          <q-spinner v-if="isActivelyStreaming(i) && msg.content" color="primary" size="20px" class="q-mt-sm" />

          <q-expansion-item v-if="msg.role === 'assistant' && msg.web_search_data?.status" icon="travel_explore" label="Web sources" dense class="web-sources q-mt-sm">
            <q-card flat bordered>
              <q-card-section class="q-py-sm">
                <div class="text-caption text-grey-7">
                  {{ msg.web_search_data.provider }} · {{ formatSearchTime(msg.web_search_data.searched_at) }}
                </div>
                <div v-if="msg.web_search_data.queries?.length" class="text-caption q-mt-xs">Queries: {{ msg.web_search_data.queries.join(' · ') }}</div>
                <div v-if="msg.web_search_data.warning" class="text-caption text-warning q-mt-xs">{{ msg.web_search_data.warning }}</div>
                <div v-for="source in msg.web_search_data.sources || []" :key="source.id" class="web-source-card q-mt-sm">
                  <a v-if="safeWebUrl(source.url)" :href="safeWebUrl(source.url)" target="_blank" rel="noopener noreferrer">[{{ source.id }}] {{ source.title }}</a>
                  <span v-else>[{{ source.id }}] {{ source.title }}</span>
                  <div class="text-caption text-grey-7">{{ source.domain }}<span v-if="source.published_at"> · {{ source.published_at }}</span></div>
                </div>
              </q-card-section>
            </q-card>
          </q-expansion-item>

          <div
            class="message-footer"
            v-if="(msg.role === 'assistant' && (msg.content?.trim() || msg.failed)) || (msg.role === 'user' && !isActivelyStreaming(i) && editingMessageIndex !== i)"
          >
            <template v-if="msg.role === 'assistant'">
              <q-btn
                v-if="msg.content?.trim()"
                flat
                dense
                round
                size="sm"
                icon="content_copy"
                class="copy-btn"
                @click="copyToClipboard(msg.content)"
              >
                <q-tooltip>Copy response</q-tooltip>
              </q-btn>
              <q-btn
                flat
                dense
                round
                size="sm"
                icon="autorenew"
                class="copy-btn"
                @click="regenerateMessage(displayMessages[i - 1]?.content, i)"
              >
                <q-tooltip>Regenerate response</q-tooltip>
              </q-btn>
              <q-btn
                v-if="msg.content?.trim()"
                flat
                dense
                round
                size="sm"
                icon="call_split"
                class="copy-btn"
                :loading="forkingIndex === i"
                :disable="streamingChat.isStreaming.value"
                @click="forkConversation(i)"
              >
                <q-tooltip>Fork conversation</q-tooltip>
              </q-btn>
              <q-btn
                v-if="ttsPlayer.isTtsAvailable.value"
                flat
                dense
                round
                size="sm"
                :icon="readingAloudIndex === i ? 'stop' : 'volume_up'"
                :color="readingAloudIndex === i ? 'negative' : undefined"
                class="copy-btn"
                @click="readingAloudIndex === i ? stopReadAloud() : readAloud(msg.content, i)"
                :disable="!msg.content || msg.content.trim().length === 0"
              >
                <q-tooltip>{{ readingAloudIndex === i ? 'Stop' : 'Read aloud' }}</q-tooltip>
              </q-btn>
              <span v-if="msg.tokens_per_second" class="message-stats">
                {{ formatStats(msg) }}
              </span>
            </template>
            <template v-else-if="msg.role === 'user'">
              <q-btn
                flat
                dense
                round
                size="sm"
                icon="content_copy"
                class="copy-btn"
                @click="copyToClipboard(msg.content)"
              >
                <q-tooltip>Copy Message</q-tooltip>
              </q-btn>
              <q-btn
                flat
                dense
                round
                size="sm"
                icon="edit"
                class="edit-btn"
                @click="startEdit(i, msg)"
              >
                <q-tooltip>Edit message</q-tooltip>
              </q-btn>
              <q-btn
                v-if="i === displayMessages.length - 1"
                flat
                dense
                round
                size="sm"
                icon="autorenew"
                class="copy-btn"
                @click="regenerateMessage(msg.content, i + 1)"
              >
                <q-tooltip>Retry</q-tooltip>
              </q-btn>
            </template>
            <span v-if="formatMessageMetadata(msg)" class="message-metadata">
              {{ formatMessageMetadata(msg) }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <div class="input-bar q-pa-none row items-end input-centered" :class="{ 'input-bar-centered': !hasMessages }">
      <SpeechToTextInput
        v-if="!voiceChatMode"
        v-model="input"
        :show-new-chat="hasMessages"
        :is-streaming="streamingChat.isStreaming.value"
        :expanded="composerExpanded"
        :context-usage="composerContextPercent"
        :context-label="composerContextLabel"
        :voice-mode="voiceChatMode"
        :attachments="pendingAttachments"
        :pdf-text-limit="pdfTextLimit"
        @error="handleSttError"
        @status="handleSttStatus"
        @send-message="sendMessage"
        @stop="stopStreaming"
        @new-chat="newChat"
        @toggle-voice-mode="toggleVoiceMode"
        @files-selected="onFilesSelected"
        @remove-attachment="removeAttachment"
        @update:pdf-text-limit="pdfTextLimit = $event"
        class="col message-input"
      />
      <VoiceChatInput
        v-else
        ref="voice"
        v-model="input"
        :show-new-chat="hasMessages"
        :is-streaming="streamingChat.isStreaming.value"
        :expanded="composerExpanded"
        :context-usage="composerContextPercent"
        :context-label="composerContextLabel"
        :end-of-utterance-ms="endOfUtteranceMs"
        :inactivity-timeout-ms="inactivityTimeoutMs"
        :muted="!ttsPlayer.isEnabled.value"
        :tts-available="ttsPlayer.isTtsAvailable.value"
        :voice-mode="voiceChatMode"
        :attachments="pendingAttachments"
        :pdf-text-limit="pdfTextLimit"
        @error="handleSttError"
        @status="handleSttStatus"
        @send-message="sendMessage"
        @stop="stopStreaming"
        @new-chat="newChat"
        @toggle-mute="handleToggleMute"
        @toggle-voice-mode="toggleVoiceMode"
        @inactivity-timeout="handleVoiceInactivityTimeout"
        @files-selected="onFilesSelected"
        @remove-attachment="removeAttachment"
        @update:pdf-text-limit="pdfTextLimit = $event"
        class="col message-input"
      />
    </div>

    <SkillsDialog
      v-model="skillsOpen"
      :active-ids="activeSkillIds"
      :inherited-ids="projectSkillIds"
      :enabled="skillsEnabled"
      @update:active-ids="updateActiveSkills"
      @update:enabled="updateSkillsEnabled"
    />

    <q-dialog v-model="deleteMessageOpen" persistent @hide="deletingMessageIndex = null">
      <q-card style="width: 380px; max-width: 90vw">
        <q-card-section class="text-h6">Delete this message?</q-card-section>
        <q-card-section>
          This user message and all messages after it will be permanently deleted.
        </q-card-section>
        <q-card-actions align="right">
          <q-btn flat label="Cancel" :disable="isDeletingMessage" v-close-popup />
          <q-btn color="negative" label="Delete" :loading="isDeletingMessage" @click="deleteMessage" />
        </q-card-actions>
      </q-card>
    </q-dialog>
  </q-page>
</template>

<script>
import { api } from 'boot/axios'
import { Marked } from 'marked'
import DOMPurify from 'dompurify'
import hljs from 'highlight.js'
import 'highlight.js/styles/base16/ashes.css' // highlightjs.org/examples
import SpeechToTextInput from 'components/SpeechToTextInput.vue'
import VoiceChatInput from 'components/VoiceChatInput.vue'
import TtsControls from 'components/TtsControls.vue'
import SkillsDialog from 'components/SkillsDialog.vue'

let ttsWarmupPromise = null
let ttsWarmupSucceeded = false
let ttsWarmupFailureNotified = false

function warmTtsForPageSession() {
  if (ttsWarmupSucceeded) return Promise.resolve()
  if (ttsWarmupPromise) return ttsWarmupPromise

  ttsWarmupFailureNotified = false
  ttsWarmupPromise = api.post('/api/tts/warmup')
    .then(() => {
      ttsWarmupSucceeded = true
    })
    .catch((error) => {
      console.error('TTS warmup failed:', error)
      throw error
    })
    .finally(() => {
      ttsWarmupPromise = null
    })

  return ttsWarmupPromise
}

const codeRenderer = {
  code(token) {
    const rawLanguage = (token.lang || '').trim().toLowerCase()
    const language = hljs.getLanguage(rawLanguage) ? rawLanguage : 'plaintext'
    const label = rawLanguage || 'text'
    const code = token.text || ''
    const highlighted = hljs.highlight(code, { language }).value
    const encodedCode = encodeURIComponent(code)

    return `<div class="code-block-wrap"><div class="code-block-header"><span class="code-lang-label">${label}</span><button class="code-copy-btn" type="button" data-code="${encodedCode}" aria-label="Copy code" title="Copy code"><span class="material-icons notranslate" aria-hidden="true">content_copy</span></button></div><pre><code class="hljs language-${language}">${highlighted}</code></pre></div>`
  }
}

// common in gemma output
const inlineLatexArrow = {
  name: 'inlineLatexArrow',
  level: 'inline',
  start(src) {
    return src.indexOf('$\\')
  },
  tokenizer(src) {
    const match = /^\$\s*\\(?:rightarrow|to)\s*\$/.exec(src)
    if (!match) return undefined

    return { type: 'inlineLatexArrow', raw: match[0], text: '→' }
  },
  renderer(token) {
    return token.text
  }
}

const marked = new Marked({ renderer: codeRenderer })
marked.use({ extensions: [inlineLatexArrow] })

// User messages reuse the same renderer but disable indented code blocks, so
// pasted prose with indented paragraphs isn't mistaken for a code block.
// Fenced ``` blocks still work — those go through the separate `fences` tokenizer.
const markedUser = new Marked({
  renderer: codeRenderer,
  tokenizer: {
    code() { return undefined }
  }
})
markedUser.use({ extensions: [inlineLatexArrow] })
import { useStreamingChat } from 'src/composables/useStreamingChat'
import { useTtsPlayer } from 'src/composables/useTtsPlayer'
import { onBeforeUnmount, onMounted} from 'vue'

const DEFAULT_MODEL_ID = import.meta.env.VITE_DEFAULT_MODEL_ID || null
// This is a composer affordance; the processor enforces file safety limits.
const MAX_ATTACHMENTS = 4

const COMPOSER_EXPAND_AT_PX = 16
const COMPOSER_COLLAPSE_AT_PX = 140

export default {
  name: 'ChatPage',
  components: {
    SpeechToTextInput,
    VoiceChatInput,
    TtsControls,
    SkillsDialog
  },
  inject: {
    getProjectName: { default: () => () => '' },
    getProjectSkillIds: { default: () => () => [] },
    refreshConversations: { default: () => () => {} }
  },
  setup() {
    const streamingChat = useStreamingChat()
    const ttsPlayer = useTtsPlayer()

    onMounted(async () => {
      await ttsPlayer.checkAvailability()
    })

    onBeforeUnmount(() => {
      streamingChat.cleanup()
      ttsPlayer.stop()
    })

    return {
      streamingChat,
      ttsPlayer
    }
  },
  data: () => ({
    input: '',
    messages: [],
    atBottom: true,
    atTop: true,
    conversationId: null,
    models: [],
    localImageInput: null,
    modelCode: null,
    pendingAttachments: [],
    pdfTextLimit: 128000,
    streamingMessageIndex: null,
    expandedThinking: {},
    useScaffolding: true,
    usePersona: true,
    personaId: 'persona1',
    reasoningEffort: 'high',
    savingReasoningEffort: false,
    reasoningEffortOptions: ['none', 'low', 'medium', 'high'].map(value => ({
      label: value.charAt(0).toUpperCase() + value.slice(1), value
    })),
    personas: [],
    ragEnabled: false,
    webSearchMode: 'off',
    persistedWebSearchMode: 'off',
    webSearchLevel: 'low',
    persistedWebSearchLevel: 'low',
    webSearchTiming: 'low',
    persistedWebSearchTiming: 'low',
    webSearchTimingRevision: 0,
    userWebSearchMode: 'off',
    userWebSearchLevel: 'low',
    userWebSearchTiming: 'low',
    webSearchQueryCount: 2,
    persistedWebSearchQueryCount: 2,
    userWebSearchQueryCount: 2,
    webSearchTimeRange: null,
    persistedWebSearchTimeRange: null,
    webSearchTimeRangeOptions: [
      { label: 'No restriction', value: null },
      { label: 'Past day', value: 'day' },
      { label: 'Past month', value: 'month' },
      { label: 'Past year', value: 'year' },
      { label: 'Custom', value: 'custom' }
    ],
    webSearchStartDate: null,
    persistedWebSearchStartDate: null,
    webSearchEndDate: null,
    persistedWebSearchEndDate: null,
    webSearchLevels: ['low', 'medium', 'high'],
    webSearchProfiles: {},
    webSearchTimingLevels: ['low', 'medium', 'high'],
    webSearchTimingProfiles: {},
    webSearchQueryOptions: [1, 2, 3, 4, 5],
    webSearchSync: Promise.resolve(true),
    skillsOpen: false,
    skillsEnabled: false,
    activeSkillIds: [],
    defaultSkillIds: [],
    llamaContextWindow: 8192,
    editingMessageIndex: null,
    editingContent: '',
    isSavingEdit: false,
    deleteMessageOpen: false,
    deletingMessageIndex: null,
    isDeletingMessage: false,
    forkingIndex: null,
    voiceChatMode: false,
    mobileSettingsOpen: false,
    readingAloudIndex: null,
    endOfUtteranceMs: 2500,
    inactivityTimeoutSec: 15,
    armTimer: null
  }),
  async mounted() {
    const modelsRes = await api.get('/api/models')
    this.models = modelsRes.data.models
    this.localImageInput = modelsRes.data.local_image_input
    this.webSearchProfiles = modelsRes.data.web_search_profiles
    this.webSearchLevels = Object.keys(this.webSearchProfiles)
    this.webSearchTimingProfiles = modelsRes.data.web_search_timing_profiles
    this.webSearchTimingLevels = Object.keys(this.webSearchTimingProfiles)
    this.webSearchQueryOptions = modelsRes.data.web_search_query_counts
    if (!this.modelCode && this.models.length > 0) {
      this.modelCode = DEFAULT_MODEL_ID || String(this.models[0].id)
    }

    const userRes = await api.get('/api/user')
    this.useScaffolding = userRes.data.use_scaffolding
    this.usePersona = userRes.data.use_persona
    this.reasoningEffort = userRes.data.reasoning_effort
    this.personaId = userRes.data.persona_id
    this.personas = userRes.data.personas || []
    this.skillsEnabled = userRes.data.use_skills || false
    this.defaultSkillIds = userRes.data.default_skill_ids || []
    if (!this.conversationId) this.activeSkillIds = this.defaultSkillIds
    this.activeSkillIds = this.defaultSkillIds
    this.llamaContextWindow = userRes.data.llama_context_window || 8192
    this.userWebSearchMode = userRes.data.web_search_mode || 'off'
    this.userWebSearchLevel = userRes.data.web_search_level || 'low'
    this.userWebSearchTiming = userRes.data.web_search_timing || 'low'
    this.userWebSearchQueryCount = userRes.data.web_search_query_count
    // A new chat starts from the user's defaults; an existing one is set by loadConversation.
    if (!this.conversationId) {
      this.webSearchMode = this.userWebSearchMode
      this.persistedWebSearchMode = this.userWebSearchMode
      this.webSearchLevel = this.userWebSearchLevel
      this.persistedWebSearchLevel = this.userWebSearchLevel
      this.webSearchTiming = this.userWebSearchTiming
      this.persistedWebSearchTiming = this.userWebSearchTiming
      this.webSearchQueryCount = this.userWebSearchQueryCount
      this.persistedWebSearchQueryCount = this.userWebSearchQueryCount
    }

    // Live context window from llama.cpp is authoritative; the stored value above is only the fallback.
    if (this.isLlamaModel) await this.fetchLlamaContext()

    // TTS output now follows voice mode (off until voice mode is enabled).
    this.ttsPlayer.setVoice(userRes.data.tts_voice || 'af_heart')
    this.ttsPlayer.setSpeed(userRes.data.tts_speed || 1.0)

    window.addEventListener('keydown', this.handleVoiceEscape)
  },
  beforeUnmount() {
    window.removeEventListener('keydown', this.handleVoiceEscape)
    this.cancelArm()
    this.clearAttachments()
  },
  watch: {
    modelCode() {
      if (this.isLlamaModel) this.fetchLlamaContext()
    },
    '$route.params.id': {
      immediate: true,
      async handler(newId, oldId) {
        if (String(newId || '') !== String(oldId || '')) this.deleteMessageOpen = false
        if (oldId !== undefined && String(newId || '') !== String(oldId || '')) this.clearAttachments()
        if (oldId !== undefined && String(newId || '') !== String(oldId || '')) this.webSearchSync = Promise.resolve(true)
        if (newId) {
          const conversationChanged = String(this.conversationId || '') !== String(newId)
          this.conversationId = newId
          if (conversationChanged) await this.loadConversation()
        } else {
          this.conversationId = null
          this.messages = []
          this.input = ''
          this.modelCode = DEFAULT_MODEL_ID
          this.webSearchMode = this.userWebSearchMode
          this.persistedWebSearchMode = this.userWebSearchMode
          this.webSearchLevel = this.userWebSearchLevel
          this.persistedWebSearchLevel = this.userWebSearchLevel
          this.webSearchTiming = this.userWebSearchTiming
          this.persistedWebSearchTiming = this.userWebSearchTiming
          this.webSearchQueryCount = this.userWebSearchQueryCount
          this.persistedWebSearchQueryCount = this.userWebSearchQueryCount
          this.webSearchTimeRange = null
          this.persistedWebSearchTimeRange = null
          this.webSearchStartDate = null
          this.persistedWebSearchStartDate = null
          this.webSearchEndDate = null
          this.persistedWebSearchEndDate = null
        }
      }
    },
    '$route.query.project'() {
      if (!this.$route.params.id) {
        this.input = ''
        this.clearAttachments()
      }
    },
    // Auto-scroll when messages change
    messages: {
      handler() {
        this.$nextTick(() => this.scrollToBottom())
      },
      deep: true
    },
    atBottom(val) {
      // re-pin so the taller composer doesn't hide the last message
      if (val) this.$nextTick(() => this.scrollToBottom())
    },
    'streamingChat.thinkingText.value'(newThinking) {
      if (this.streamingMessageIndex !== null) {
        if (newThinking && !this.expandedThinking[this.streamingMessageIndex]) {
          this.expandedThinking[this.streamingMessageIndex] = true
        }
      }
    },
    'streamingChat.loadingPhase.value'(newPhase) {
      if (newPhase === 'responding' && this.streamingMessageIndex !== null) {
        const index = this.streamingMessageIndex
        setTimeout(() => {
          this.expandedThinking[index] = false
        }, 600)
      }
    },
    'streamingChat.responseText.value'(newText, oldText) {
      if (this.ttsPlayer.isEnabled.value && newText) {
        const newChunk = newText.slice(oldText?.length || 0)
        if (newChunk) {
          this.ttsPlayer.feedText(newChunk)
        }
      }
    },
    'streamingChat.isStreaming.value'(isStreaming) {
      if (isStreaming) {
        // New response: retry streaming and reset playback state.
        this.ttsPlayer.startResponse()
      } else if (this.ttsPlayer.isEnabled.value) {
        // Streaming ended: flush any remaining buffered text.
        this.ttsPlayer.flushBuffer()
      }
    },

    'ttsPlayer.playbackWarning.value'(message) {
      if (message) this.$q.notify({ type: 'warning', message, timeout: 5000 })
    },

    'ttsPlayer.isPlaying.value'(playing) {
      // Revert the per-message read-aloud button once playback stops.
      if (!playing) this.readingAloudIndex = null
    },
    voiceShouldListen(newVal, oldVal) {
      if (newVal && !oldVal) {
        this.scheduleArm()
      } else if (!newVal && oldVal) {
        this.cancelArm()
        this.$refs.voice?.stopRecording()
      }
    }
  },
  computed: {
    hasMessages() {
      return this.messages.length > 0
    },
    composerExpanded() {
      if (!this.hasMessages) return true
      return this.atBottom && !this.streamingChat.isStreaming.value
    },
    toolbarExpanded() {
      if (this.$q.screen.lt.md) return this.mobileSettingsOpen
      if (!this.hasMessages) return true
      return this.atTop
    },
    modelOptions() {
      return this.models.map(m => ({
        label: String(m.id),
        value: String(m.id)
      }))
    },
    personaOptions() {
      return [
        { label: 'Off', value: 'off' },
        ...this.personas.map(p => ({ label: p.name, value: p.id }))
      ]
    },
    webSearchOptions() {
      return [
        { label: 'Off', value: 'off' },
        { label: 'Auto', value: 'auto' },
        { label: 'On', value: 'always' }
      ]
    },
    webSearchModeIndex: {
      get() {
        const index = this.webSearchOptions.findIndex(option => option.value === this.webSearchMode)
        return index === -1 ? 0 : index
      },
      set(value) {
        const option = this.webSearchOptions[value]
        if (option && option.value !== this.webSearchMode) {
          this.webSearchMode = option.value
          this.updateWebSearchMode(option.value)
        }
      }
    },
    webSearchLevelLabels() {
      return this.webSearchLevels.map(level => level.charAt(0).toUpperCase() + level.slice(1))
    },
    webSearchLevelIndex: {
      get() {
        const index = this.webSearchLevels.indexOf(this.webSearchLevel)
        return index === -1 ? 0 : index
      },
      set(value) {
        const level = this.webSearchLevels[value]
        if (level && level !== this.webSearchLevel) this.updateWebSearchLevel(level)
      }
    },
    webSearchTimingLabels() {
      return this.webSearchTimingLevels.map(level => level.charAt(0).toUpperCase() + level.slice(1))
    },
    webSearchTimingIndex: {
      get() {
        const index = this.webSearchTimingLevels.indexOf(this.webSearchTiming)
        return index === -1 ? 0 : index
      },
      set(value) {
        const level = this.webSearchTimingLevels[value]
        if (level && level !== this.webSearchTiming) this.updateWebSearchTiming(level)
      }
    },
    newChatProjectName() {
      return this.$route.params.id ? '' : this.getProjectName(Number(this.$route.query.project))
    },
    projectSkillIds() {
      return this.getProjectSkillIds(this.conversationId)
    },
    skillsLabel() {
      const count = new Set([...this.activeSkillIds, ...this.projectSkillIds]).size
      return this.skillsEnabled && count ? `Skills (${count})` : 'Skills'
    },
    personaSelection: {
      get() {
        return this.usePersona ? this.personaId : 'off'
      },
      set(value) {
        if (value === 'off') {
          this.usePersona = false
        } else {
          this.usePersona = true
          this.personaId = value
        }
      }
    },
    displayMessages() {
      return this.messages.map((msg, index) => {
        if (index === this.streamingMessageIndex && this.streamingChat.isStreaming.value) {
          return {
            ...msg,
            thinking: this.streamingChat.thinkingText.value,
            content: this.streamingChat.responseText.value,
            repo_segments: this.streamingChat.repoSegments.value
          }
        }
        return msg
      })
    },
    isLlamaModel() {
      const code = (this.modelCode || '').toLowerCase()
      return code.includes('llama') || code.includes('local') || code.endsWith('.gguf')
    },
    selectedModel() {
      return this.models.find(m => String(m.id) === String(this.modelCode)) || null
    },
    imagesSupported() {
      return this.selectedModel?.owned_by === 'local' && this.localImageInput !== false
    },
    modelLabel() {
      return this.selectedModel ? String(this.selectedModel.id).split('/').pop() : 'This model'
    },
    lastContextTokens() {
      for (let i = this.messages.length - 1; i >= 0; i--) {
        const msg = this.messages[i]
        if (msg.role === 'assistant' && msg.total_tokens) {
          return msg.total_tokens
        }
      }
      return 0
    },
    contextUsageRatio() {
      if (!this.llamaContextWindow) return 0
      return Math.min(1, Math.max(0, this.lastContextTokens / this.llamaContextWindow))
    },
    composerContextPercent() {
      if (!this.isLlamaModel || !this.hasMessages) return null
      return Math.round(this.contextUsageRatio * 100)
    },
    composerContextLabel() {
      if (this.composerContextPercent === null) return null
      return `${this.lastContextTokens.toLocaleString()} / ${this.llamaContextWindow.toLocaleString()}`
    },
    assistantBusy() {
      return this.streamingChat.isStreaming.value || this.ttsPlayer.isPlaying.value
    },
    canRetryStreamError() {
      const streamError = this.streamingChat.error.value
      return !!streamError && streamError.streamStarted !== false
    },
    voiceShouldListen() {
      return this.voiceChatMode && !this.assistantBusy && this.editingMessageIndex === null
    },
    inactivityTimeoutMs() {
      // The slider's top position (> 60 s) means "off" — pass 0 to disable.
      return this.inactivityTimeoutSec > 60 ? 0 : this.inactivityTimeoutSec * 1000
    }
  },
  methods: {
    toggleMobileSettings() {
      this.mobileSettingsOpen = !this.mobileSettingsOpen
    },
    handleSttError(error) {
      console.error('Speech recognition error:', error)
      this.$q?.notify?.({
        type: 'negative',
        message: `Mic error: ${error.message || error}`,
        timeout: 3000
      })
    },
    handleSttStatus(status) {
      console.log('Speech status:', status)
    },
    // Debounce the start so a brief assistant-busy flicker can't flap the mic.
    scheduleArm() {
      this.cancelArm()
      this.armTimer = setTimeout(() => {
        this.armTimer = null
        if (!this.voiceShouldListen) return
        this.$nextTick(() => {
          this.$refs.voice?.startRecording().catch((err) => {
            this.$q?.notify?.({
              type: 'negative',
              message: `Mic error: ${err?.message || err}`,
              timeout: 3000
            })
          })
        })
      }, 300)
    },
    cancelArm() {
      if (this.armTimer) {
        clearTimeout(this.armTimer)
        this.armTimer = null
      }
    },
    handleRetry() {
      this.streamingChat.dismissError()
      const lastUser = [...this.messages].reverse().find(message => message.role === 'user')
      if (lastUser) this.regenerateFromMessage(lastUser.content)
    },
    stopStreaming() {
      // Commit whatever streamed so far before flipping isStreaming off, so the
      // visible text doesn't briefly flash to empty.
      if (this.streamingMessageIndex !== null) {
        const msg = this.messages[this.streamingMessageIndex]
        msg.thinking = this.streamingChat.thinkingText.value
        msg.content = this.streamingChat.responseText.value
      }
      this.streamingChat.stop()
    },
    handleVoiceEscape(event) {
      if (event.key !== 'Escape') return
      if (!this.voiceChatMode) return
      if (this.editingMessageIndex !== null) return
      if (!this.streamingChat.isStreaming.value && !this.ttsPlayer.isPlaying.value) return

      event.preventDefault()
      this.streamingChat.stop()
      this.ttsPlayer.stop()
      this.$nextTick(() => {
        this.$refs.voice?.startRecording().catch((err) => {
          this.$q?.notify?.({
            type: 'negative',
            message: `Mic error: ${err?.message || err}`,
            timeout: 3000
          })
        })
      })
    },
    getLoadingText() {
      const phase = this.streamingChat.loadingPhase.value
      switch (phase) {
        case 'connecting':
          return 'Connecting...'
        case 'thinking':
          return 'Analyzing your request...'
        case 'responding':
          return 'Generating response...'
        default:
          return 'Processing...'
      }
    },
    newChat() {
      this.clearAttachments()
      if (this.$route.params.id) {
        this.$router.push('/chat')
      } else {
        this.conversationId = null
        this.messages = []
        this.input = ''
        this.modelCode = DEFAULT_MODEL_ID
        this.activeSkillIds = this.defaultSkillIds
        this.webSearchMode = 'off'
        this.persistedWebSearchMode = 'off'
        this.webSearchTimeRange = null
        this.persistedWebSearchTimeRange = null
        this.webSearchStartDate = null
        this.persistedWebSearchStartDate = null
        this.webSearchEndDate = null
        this.persistedWebSearchEndDate = null
        this.webSearchSync = Promise.resolve(true)
      }
    },
    onFilesSelected(files) {
      const room = Math.max(0, MAX_ATTACHMENTS - this.pendingAttachments.length)
      if (files.length > room) {
        this.$q.notify({
          message: `You can attach up to ${MAX_ATTACHMENTS} files`,
          position: 'top',
          timeout: 2000
        })
      }

      files.slice(0, room).forEach((file) => {
        const isPdf = file.type === 'application/pdf' || file.name.toLowerCase().endsWith('.pdf')
        this.pendingAttachments.push({
          file,
          filename: file.name,
          kind: isPdf ? 'pdf' : 'image',
          url: isPdf ? null : URL.createObjectURL(file)
        })
      })
    },
    removeAttachment(index) {
      const [removed] = this.pendingAttachments.splice(index, 1)
      if (!removed) return
      this.revokePreview(removed)
    },
    clearAttachments() {
      this.pendingAttachments.forEach((entry) => {
        this.revokePreview(entry)
      })
      this.pendingAttachments = []
    },
    revokePreview(entry) {
      if (entry.url) {
        URL.revokeObjectURL(entry.url)
      }
    },
    async loadConversation() {
      try {
        const res = await api.get(`/api/conversations/${this.conversationId}`)
        this.messages = res.data.messages
        this.modelCode = res.data.model_code || DEFAULT_MODEL_ID
        this.ragEnabled = res.data.rag_enabled || false
        this.webSearchMode = res.data.web_search_mode || 'off'
        this.persistedWebSearchMode = this.webSearchMode
        this.webSearchLevel = res.data.web_search_level || 'low'
        this.persistedWebSearchLevel = this.webSearchLevel
        this.webSearchTiming = res.data.web_search_timing || 'low'
        this.persistedWebSearchTiming = this.webSearchTiming
        this.webSearchQueryCount = res.data.web_search_query_count
        this.persistedWebSearchQueryCount = this.webSearchQueryCount
        this.webSearchTimeRange = res.data.web_search_time_range || null
        this.persistedWebSearchTimeRange = this.webSearchTimeRange
        this.webSearchStartDate = res.data.web_search_start_date || null
        this.persistedWebSearchStartDate = this.webSearchStartDate
        this.webSearchEndDate = res.data.web_search_end_date || null
        this.persistedWebSearchEndDate = this.webSearchEndDate
        this.skillsEnabled = res.data.use_skills || false
        this.activeSkillIds = res.data.skill_ids || []
        return true
      } catch (err) {
        console.error('Error loading conversation', err)
        return false
      }
    },
    async updateActiveSkills(ids) {
      const previousIds = this.activeSkillIds
      const previousEnabled = this.skillsEnabled
      // Checking a box turns skills on; unchecking never turns them off.
      const enabling = ids.length > previousIds.length && !this.skillsEnabled

      this.activeSkillIds = ids
      if (enabling) this.skillsEnabled = true

      if (!this.conversationId) return  // held locally; applied on first send

      const payload = { skill_ids: ids }
      if (enabling) payload.use_skills = true

      try {
        await api.patch(`/api/conversations/${this.conversationId}`, { conversation: payload })
      } catch (err) {
        console.error('Error updating skills:', err)
        this.activeSkillIds = previousIds
        this.skillsEnabled = previousEnabled
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update skills',
          position: 'top',
          timeout: 2000
        })
      }
    },
    async updateSkillsEnabled(value) {
      const previous = this.skillsEnabled
      this.skillsEnabled = value
      if (!this.conversationId) return  // held locally; applied on first send

      try {
        await api.patch(`/api/conversations/${this.conversationId}`, {
          conversation: { use_skills: value }
        })
      } catch (err) {
        console.error('Error updating skills toggle:', err)
        this.skillsEnabled = previous
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update skills setting',
          position: 'top',
          timeout: 2000
        })
      }
    },
    async updateRagEnabled(value) {
      if (!this.conversationId) return  // toggle is remembered locally; applied on first send
      try {
        await api.patch(`/api/conversations/${this.conversationId}`, {
          conversation: { rag_enabled: value }
        })
      } catch (err) {
        console.error('Error updating RAG setting:', err)
        this.ragEnabled = !value
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update Personal Context setting',
          position: 'top',
          timeout: 2000
        })
      }
    },
    // Always updates the user default and, when a conversation exists, pins it there too.
    updateWebSearchMode(value) {
      const conversationId = this.conversationId

      this.webSearchSync = this.webSearchSync.then(async () => {
        if (conversationId) {
          await api.patch(`/api/conversations/${conversationId}/web_search_settings`, {
            web_search: { web_search_mode: value }
          })
        } else {
          await api.patch('/api/user', { user: { web_search_mode: value } })
        }
        this.userWebSearchMode = value
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchMode = value
        return true
      }).catch((err) => {
        console.error('Error updating web research mode:', err)
        if (this.conversationId === conversationId) {
          this.webSearchMode = this.persistedWebSearchMode
          this.$q.notify({ type: 'negative', message: 'Failed to update web research setting', position: 'top', timeout: 2000 })
        }
        return false
      })
      return this.webSearchSync
    },
    updateWebSearchLevel(value) {
      const conversationId = this.conversationId
      const previous = this.webSearchLevel
      this.webSearchLevel = value  // optimistic; reverted on failure

      this.webSearchSync = this.webSearchSync.then(async () => {
        if (conversationId) {
          await api.patch(`/api/conversations/${conversationId}/web_search_settings`, {
            web_search: { web_search_level: value }
          })
        } else {
          await api.patch('/api/user', { user: { web_search_level: value } })
        }
        this.userWebSearchLevel = value
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchLevel = value
        return true
      }).catch((err) => {
        console.error('Error updating web research level:', err)
        if (this.conversationId === conversationId) {
          this.webSearchLevel = previous
          this.$q.notify({ type: 'negative', message: 'Failed to update web research setting', position: 'top', timeout: 2000 })
        }
        return false
      })
    },
    updateWebSearchQueryCount(value) {
      const conversationId = this.conversationId
      this.webSearchQueryCount = value

      this.webSearchSync = this.webSearchSync.then(async () => {
        if (conversationId) {
          await api.patch(`/api/conversations/${conversationId}/web_search_settings`, {
            web_search: { web_search_query_count: value }
          })
        } else {
          await api.patch('/api/user', { user: { web_search_query_count: value } })
        }
        this.userWebSearchQueryCount = value
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchQueryCount = value
        return true
      }).catch((err) => {
        console.error('Error updating web research query count:', err)
        if (this.conversationId === conversationId) {
          this.webSearchQueryCount = this.persistedWebSearchQueryCount
          this.$q.notify({ type: 'negative', message: 'Failed to update web research setting', position: 'top', timeout: 2000 })
        }
        return false
      })
      return this.webSearchSync
    },
    updateWebSearchTiming(value) {
      const conversationId = this.conversationId
      const revision = ++this.webSearchTimingRevision
      this.webSearchTiming = value

      this.webSearchSync = this.webSearchSync.then(async () => {
        if (conversationId) {
          await api.patch(`/api/conversations/${conversationId}/web_search_settings`, {
            web_search: { web_search_timing: value }
          })
        } else {
          await api.patch('/api/user', { user: { web_search_timing: value } })
        }
        this.userWebSearchTiming = value
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchTiming = value
        return true
      }).catch((err) => {
        console.error('Error updating web search timing:', err)
        if (this.conversationId === conversationId) {
          if (this.webSearchTimingRevision === revision) {
            this.webSearchTiming = this.persistedWebSearchTiming
          }
          this.$q.notify({ type: 'negative', message: 'Failed to update web research setting', position: 'top', timeout: 2000 })
        }
        return false
      })
      return this.webSearchSync
    },
    updateWebSearchTimeRange(value) {
      const conversationId = this.conversationId
      const previous = this.persistedWebSearchTimeRange
      this.webSearchTimeRange = value

      if (!conversationId) {
        this.persistedWebSearchTimeRange = value
        return Promise.resolve(true)
      }

      this.webSearchSync = this.webSearchSync.then(async () => {
        await api.patch(`/api/conversations/${conversationId}`, {
          conversation: { web_search_time_range: value }
        })
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchTimeRange = value
        return true
      }).catch((err) => {
        console.error('Error updating web search time range:', err)
        if (this.conversationId === conversationId) {
          this.webSearchTimeRange = previous
          this.$q.notify({ type: 'negative', message: 'Failed to update web search time range', position: 'top', timeout: 2000 })
        }
        return false
      })
      return this.webSearchSync
    },
    updateWebSearchDate(boundary, value) {
      const conversationId = this.conversationId
      const previousStart = this.persistedWebSearchStartDate
      const previousEnd = this.persistedWebSearchEndDate
      const startDate = boundary === 'start' ? value : this.webSearchStartDate
      const endDate = boundary === 'end' ? value : this.webSearchEndDate
      this.webSearchStartDate = startDate
      this.webSearchEndDate = endDate

      if (!conversationId) {
        this.persistedWebSearchStartDate = startDate
        this.persistedWebSearchEndDate = endDate
        return Promise.resolve(true)
      }

      this.webSearchSync = this.webSearchSync.then(async () => {
        await api.patch(`/api/conversations/${conversationId}`, {
          conversation: {
            web_search_start_date: startDate || null,
            web_search_end_date: endDate || null
          }
        })
        if (this.conversationId !== conversationId) return true
        this.persistedWebSearchStartDate = startDate
        this.persistedWebSearchEndDate = endDate
        return true
      }).catch((err) => {
        console.error('Error updating custom web search dates:', err)
        if (this.conversationId === conversationId) {
          this.webSearchStartDate = previousStart
          this.webSearchEndDate = previousEnd
          this.$q.notify({ type: 'negative', message: 'Failed to update custom web search dates', position: 'top', timeout: 2000 })
        }
        return false
      })
      return this.webSearchSync
    },
    async sendMessage() {
      const text = this.input.trim()
      const model = this.modelCode
      const attachments = this.pendingAttachments
      const imageAttachments = attachments.filter(attachment => attachment.kind === 'image')
      const pdfAttachments = attachments.filter(attachment => attachment.kind === 'pdf')
      const conversationIdAtSend = this.conversationId

      if (!text && !attachments.length) return
      if (!await this.webSearchSync) return
      if (this.conversationId !== conversationIdAtSend) return
      if (imageAttachments.length && !this.imagesSupported) {
        this.$q.notify({ type: 'negative', message: `${this.modelLabel} does not accept images. Your selected images are still here.`, timeout: 3000 })
        return
      }
      // Stop any current TTS playback
      if (this.ttsPlayer.isEnabled.value) {
        this.ttsPlayer.stop()
      }

      const isNew = !this.conversationId

      if (isNew) {
        const convRes = await api.post('/api/conversations', {
          conversation: { project_id: this.$route.query.project || null }
        })
        this.conversationId = convRes.data.id
        await this.$router.replace(`/chat/${this.conversationId}`)

        // Toolbar settings chosen before the first send are applied here.
        const initial = {
          use_skills: this.skillsEnabled,
          skill_ids: this.activeSkillIds,
          web_search_time_range: this.webSearchTimeRange,
          web_search_start_date: this.webSearchStartDate,
          web_search_end_date: this.webSearchEndDate
        }
        if (this.ragEnabled) initial.rag_enabled = true
        await api.patch(`/api/conversations/${this.conversationId}`, { conversation: initial })
      }

      // Add user message immediately (optimistic UI)
      const userIndex = this.messages.length
      const optimisticImages = attachments.map(attachment => ({
        url: attachment.url,
        filename: attachment.filename
      })).filter(image => image.url)
      const optimisticPdfs = pdfAttachments.map(attachment => ({ filename: attachment.filename }))
      this.messages.push({
        role: 'user',
        content: text,
        images: optimisticImages,
        pdfs: optimisticPdfs,
        created_at: new Date().toISOString()
      })
      this.input = ''
      this.pendingAttachments = []

      // Add placeholder for incoming stream
      const myIndex = this.messages.length
      this.streamingMessageIndex = myIndex
      this.messages.push({
        role: 'assistant',
        content: '',
        thinking: '',
        created_at: new Date().toISOString()
      })

      const token = localStorage.getItem('jwt')

      // Stream the response (composable handles state, computed merges into display)
      await this.streamingChat.sendMessage(
        this.conversationId,
        text,
        token,
        model,
        {
          attachments: attachments.map(attachment => attachment.file),
          pdfTextLimit: this.pdfTextLimit
        }
      )

      const streamedMessage = this.messages[myIndex]
      if (streamedMessage) {
        streamedMessage.thinking = this.streamingChat.thinkingText.value
        streamedMessage.content = this.streamingChat.responseText.value
      }
      const finalStats = this.streamingChat.stats.value
      if (finalStats && streamedMessage) {
        streamedMessage.total_tokens = finalStats.total_tokens
        streamedMessage.tokens_per_second = finalStats.tokens_per_second
        streamedMessage.generation_ms = finalStats.generation_ms
      }
      if (this.streamingChat.metadata.value && streamedMessage) {
        Object.assign(streamedMessage, this.streamingChat.metadata.value)
      }

      const streamError = this.streamingChat.error.value
      const failedBeforeStream = streamError?.streamStarted === false
      if (failedBeforeStream) {
        this.messages.splice(userIndex)
        this.input = text
        this.pendingAttachments = attachments
      } else if (streamError) {
        streamedMessage.failed = true
      } else if (!this.streamingChat.wasStopped.value) {
        if (this.$route.params.id !== String(this.conversationId)) {
          await this.$router.replace(`/chat/${this.conversationId}`)
        }
        if (await this.loadConversation()) {
          attachments.forEach(attachment => this.revokePreview(attachment))
        }
      }

      if (this.streamingMessageIndex === myIndex) {
        this.streamingMessageIndex = null
      }
      await this.refreshConversations(
        isNew && !streamError && !this.streamingChat.wasStopped.value ? this.conversationId : null
      )
    },
    scrollToBottom() {
      const el = this.$refs.chatWindow
      if (el) el.scrollTop = el.scrollHeight
    },
    onChatScroll() {
      const el = this.$refs.chatWindow
      if (!el) return
      this.atTop = el.scrollTop <= 8
      const distanceFromBottom = el.scrollHeight - el.scrollTop - el.clientHeight
      if (this.atBottom && distanceFromBottom > COMPOSER_COLLAPSE_AT_PX) {
        this.atBottom = false
      } else if (!this.atBottom && distanceFromBottom <= COMPOSER_EXPAND_AT_PX) {
        this.atBottom = true
      }
    },
    isActivelyStreaming(index) {
      return index === this.streamingMessageIndex && this.streamingChat.isStreaming.value
    },
    formatMessage(text) {
      return this.sanitizeMarkdown(marked.parse(text))
    },
    getPiDisplaySegments(msg) {
      if (msg.repo_segments && msg.repo_segments.length) {
        return msg.repo_segments.map((seg, i) => ({
          text: seg.text,
          activities: i > 0 ? seg.activities : []
        }))
      }
      if (msg.pi_data && msg.pi_data.segment_breaks && msg.pi_data.segment_breaks.length) {
        const content = Array.from(msg.content || '')
        const breaks = [0, ...msg.pi_data.segment_breaks, content.length]
        const activities = msg.pi_data.activities || []
        const segments = []
        for (let i = 0; i < breaks.length - 1; i++) {
          segments.push({
            text: content.slice(breaks[i], breaks[i + 1]).join(''),
            activities: i > 0 ? [activities[i - 1] || ''] : []
          })
        }
        return segments
      }
      return null
    },
    formatUserMessage(text) {
      return this.sanitizeMarkdown(markedUser.parse(text))
    },
    sanitizeMarkdown(html) {
      return DOMPurify.sanitize(html, {
        FORBID_TAGS: ['style', 'form', 'svg', 'math', 'iframe', 'object', 'embed', 'img', 'picture', 'video', 'audio', 'source', 'track'],
        FORBID_ATTR: ['style'],
        ALLOW_DATA_ATTR: true
      })
    },
    webResearchProgressLabel(research) {
      const labels = {
        deciding: 'Deciding whether to research…',
        searching: `Searching: ${(research.queries || []).join(' · ')}`,
        fetching: 'Reading web sources…',
        complete: 'Web research complete',
        partial: 'Web research partially complete',
        failed: research.warning || 'Web research unavailable'
      }
      return labels[research.stage] || 'Researching the web…'
    },
    formatSearchTime(value) {
      return value ? new Date(value).toLocaleString() : 'Research attempted'
    },
    safeWebUrl(value) {
      try {
        const url = new URL(value)
        return ['http:', 'https:'].includes(url.protocol) ? url.href : null
      } catch {
        return null
      }
    },

    async copyTextWithFallback(text, successMessage) {
      if (navigator.clipboard && navigator.clipboard.writeText) {
        await navigator.clipboard.writeText(text)
      } else {
        const textArea = document.createElement('textarea')
        textArea.value = text
        textArea.style.position = 'fixed'
        textArea.style.left = '-999999px'
        document.body.appendChild(textArea)
        textArea.select()
        document.execCommand('copy')
        document.body.removeChild(textArea)
      }

      this.$q.notify({
        type: 'positive',
        message: successMessage,
        position: 'top',
        timeout: 2000
      })
    },

    async handleMessageContentClick(event) {
      const button = event.target.closest('.code-copy-btn')

      if (!button) return

      const encodedCode = button.getAttribute('data-code')
      const code = decodeURIComponent(encodedCode || '')

      await this.copyTextWithFallback(code, 'Copied to clipboard')

      const originalHtml = button.innerHTML
      button.innerHTML = '<span class="material-icons notranslate" aria-hidden="true">check</span>'
      button.disabled = true

      setTimeout(() => {
        button.innerHTML = originalHtml
        button.disabled = false
      }, 1200)
    },

    async copyToClipboard(text, toastMessage = 'Copied to clipboard') {
      await this.copyTextWithFallback(text, toastMessage)
    },

    formatStats(msg) {
      const total = msg.total_tokens != null ? msg.total_tokens.toLocaleString() : '?'
      const tps = msg.tokens_per_second != null ? msg.tokens_per_second.toFixed(1) : '?'
      return `${total} tokens · ${tps} tok/s`
    },

    formatMessageMetadata(msg) {
      const parts = []
      if (msg.role === 'assistant') {
        if (msg.model_label) parts.push(msg.model_label)
        if (msg.persona_label) parts.push(msg.persona_label)
      }
      if (msg.created_at) {
        const date = new Date(msg.created_at)
        if (!Number.isNaN(date.getTime())) {
          parts.push(new Intl.DateTimeFormat(undefined, {
            dateStyle: 'medium',
            timeStyle: 'short'
          }).format(date))
        }
      }
      return parts.join(' · ')
    },

    async updateScaffoldingPreference(value) {
      try {
        await api.patch('/api/user', {
          user: { use_scaffolding: value }
        })
      } catch (err) {
        console.error('Error updating scaffolding preference:', err)
        this.useScaffolding = !value
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update preference',
          position: 'top',
          timeout: 2000
        })
      }
    },

    async fetchLlamaContext() {
      try {
        const res = await api.get('/api/models/llama_context')
        if (res.data.n_ctx) this.llamaContextWindow = res.data.n_ctx
      } catch (err) {
        console.error('Error fetching llama context window:', err)
      }
    },

    async updateReasoningEffort(value) {
      this.savingReasoningEffort = true
      try {
        const response = await api.patch('/api/user', { user: { reasoning_effort: value } })
        this.reasoningEffort = response.data.reasoning_effort
      } catch (err) {
        console.error('Error updating reasoning level:', err)
        this.$q.notify({ type: 'negative', message: 'Failed to save reasoning level' })
      } finally {
        this.savingReasoningEffort = false
      }
    },

    async updatePersonaSelection(value) {
      const prevUsePersona = value === 'off' ? true : this.usePersona
      const prevPersonaId = this.personaId
      const payload = value === 'off'
        ? { use_persona: false }
        : { use_persona: true, persona_id: value }
      try {
        await api.patch('/api/user', { user: payload })
      } catch (err) {
        console.error('Error updating persona preference:', err)
        this.usePersona = prevUsePersona
        this.personaId = prevPersonaId
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update preference',
          position: 'top',
          timeout: 2000
        })
      }
    },

    // Voice-mode button in the composer.
    toggleVoiceMode() {
      const next = !this.voiceChatMode
      this.voiceChatMode = next
      if (next && this.webSearchMode !== 'off') {
        this.webSearchMode = 'off'
        this.updateWebSearchMode('off')
      }
      this.handleVoiceModeChange(next)
    },

    // Voice mode owns TTS output: entering it turns voice output on by default.
    async handleVoiceModeChange(value) {
      this.ttsPlayer.setEnabled(value)
      // Warm the TTS engine on entry so its one-time cold start doesn't delay the first reply.
      if (value) {
        warmTtsForPageSession().catch((error) => {
          if (ttsWarmupFailureNotified || !this.voiceChatMode) return
          ttsWarmupFailureNotified = true
          const message = error.response?.data?.error || 'TTS warmup failed. Voice replies may start slowly.'
          this.$q.notify({ type: 'warning', message, timeout: 4000 })
        })
      }
      await this.updateTtsPreference({ tts_enabled: value })
    },

    // Silence timeout: leave voice mode instead of stranding the mic off in it.
    handleVoiceInactivityTimeout() {
      this.voiceChatMode = false
      this.handleVoiceModeChange(false)
    },

    // Mute button in the composer: toggle voice output without leaving voice mode.
    async handleToggleMute() {
      const enabled = !this.ttsPlayer.isEnabled.value
      this.ttsPlayer.setEnabled(enabled)
      await this.updateTtsPreference({ tts_enabled: enabled })
    },

    async handleTtsVoiceChange(value) {
      this.ttsPlayer.setVoice(value)
      await this.updateTtsPreference({ tts_voice: value })
    },

    async handleTtsSpeedChange(value) {
      this.ttsPlayer.setSpeed(value)
      await this.updateTtsPreference({ tts_speed: value })
    },

    async updateTtsPreference(prefs) {
      try {
        await api.patch('/api/user', {
          user: prefs
        })
      } catch (err) {
        console.error('Error updating TTS preference:', err)
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update TTS preference',
          position: 'top',
          timeout: 2000
        })
      }
    },

    async readAloud(text, index) {
      if (!text || text.trim().length === 0) return

      // Stop current playback; the isPlaying watcher clears the old index first.
      this.ttsPlayer.stop()
      await this.$nextTick()
      this.readingAloudIndex = index

      try {
        await this.ttsPlayer.speak(text)
      } catch (err) {
        console.error('Error reading aloud:', err)
        this.readingAloudIndex = null
        this.$q.notify({
          type: 'negative',
          message: 'Failed to read aloud',
          position: 'top',
          timeout: 2000
        })
      }
    },

    stopReadAloud() {
      this.ttsPlayer.stop()
      this.readingAloudIndex = null
    },

    startEdit(index, message) {
      this.editingMessageIndex = index
      this.editingContent = message.content
    },

    cancelEdit() {
      this.editingMessageIndex = null
      this.editingContent = ''
    },

    async deleteMessage() {
      if (this.deletingMessageIndex === null || this.isDeletingMessage) return

      const messageIndex = this.deletingMessageIndex
      const message = this.messages[messageIndex]
      if (!message?.id) throw new Error('Cannot delete an unpersisted message')
      const conversationId = this.conversationId

      if (this.streamingChat.isStreaming.value) this.streamingChat.stop()
      this.isDeletingMessage = true

      try {
        await api.delete(`/api/conversations/${conversationId}/messages/${message.id}`)

        if (String(this.conversationId) === String(conversationId)) {
          this.messages = this.messages.slice(0, messageIndex)
          this.cancelEdit()
        }
        this.deleteMessageOpen = false
        await this.refreshConversations()
      } finally {
        this.isDeletingMessage = false
      }
    },

    async saveEdit() {
      if (!this.editingContent.trim() || this.isSavingEdit) return

      if (this.streamingChat.isStreaming.value) {
        this.streamingChat.stop()
      }

      const messageIndex = this.editingMessageIndex
      const newContent = this.editingContent
      let message = this.messages[messageIndex]

      if (!message.id) {
        await this.loadConversation()
        message = this.messages[messageIndex]
      }

      this.isSavingEdit = true

      try {
        await api.patch(
          `/api/conversations/${this.conversationId}/messages/${message.id}`,
          { content: newContent }
        )
      } catch (err) {
        console.error('Error updating message:', err)
        this.$q.notify({
          type: 'negative',
          message: 'Failed to update message',
          position: 'top',
          timeout: 2000
        })
        this.isSavingEdit = false
        return
      }

      message.content = newContent

      // Remove all messages after the edited one
      this.messages = this.messages.slice(0, messageIndex + 1)

      this.editingMessageIndex = null
      this.editingContent = ''
      this.isSavingEdit = false

      this.regenerateFromMessage(newContent)
    },

    async regenerateMessage(message, messageIndex) {
      if (!message) return
      // Id anchors the server-side truncation; absent falls back to dropping trailing messages.
      const messageId = this.messages[messageIndex]?.id
      this.messages = this.messages.slice(0, messageIndex)
      this.regenerateFromMessage(message, messageId)
    },
    async regenerateFromMessage(userMessageContent, messageId = null) {
      // Add placeholder for incoming stream
      const myIndex = this.messages.length
      this.streamingMessageIndex = myIndex
      this.messages.push({
        role: 'assistant',
        content: '',
        thinking: '',
        created_at: new Date().toISOString()
      })

      const token = localStorage.getItem('jwt')

      // Stream the new response
      await this.streamingChat.sendMessage(
        this.conversationId,
        userMessageContent,
        token,
        this.modelCode,
        { regenerating: true, regeneratingMessageId: messageId }
      )

      // Update placeholder with final content
      const streamedMessage = this.messages[myIndex]
      streamedMessage.thinking = this.streamingChat.thinkingText.value
      streamedMessage.content = this.streamingChat.responseText.value

      if (this.streamingChat.stats.value) Object.assign(streamedMessage, this.streamingChat.stats.value)
      if (this.streamingChat.metadata.value) Object.assign(streamedMessage, this.streamingChat.metadata.value)

      if (this.streamingChat.error.value) {
        streamedMessage.failed = true
      } else if (!this.streamingChat.wasStopped.value) {
        await this.loadConversation()
      }

      if (this.streamingMessageIndex === myIndex) {
        this.streamingMessageIndex = null
      }

      this.refreshConversations()
    },

    async forkConversation(index) {
      if (this.forkingIndex !== null) return
      this.forkingIndex = index

      try {
        // Streamed messages have no id until the conversation is reloaded.
        if (!this.messages[index].id) await this.loadConversation()

        const messageId = this.messages[index]?.id
        if (!messageId) throw new Error('Message has no id')

        const res = await api.post(
          `/api/conversations/${this.conversationId}/fork`,
          { message_id: messageId }
        )

        this.refreshConversations()
        this.$router.push(`/chat/${res.data.id}`)
      } catch (err) {
        console.error('Error forking conversation', err)
        this.$q.notify({
          type: 'negative',
          message: 'Failed to fork conversation',
          position: 'top',
          timeout: 2000
        })
      } finally {
        this.forkingIndex = null
      }
    }
  }
}
</script>

<style scoped>
.chat-page {
  height: 100vh;
  overflow: hidden;
}
.toolbar-wrap {
  display: grid;
  grid-template-rows: 1fr;
  flex-shrink: 0;
  padding-top: 12px;
  transition: grid-template-rows 0.25s ease;
}
.toolbar-wrap.toolbar-collapsed {
  grid-template-rows: 0fr;
}
.toolbar-wrap.toolbar-collapsed:hover,
.toolbar-wrap.toolbar-collapsed:focus-within {
  grid-template-rows: 1fr;
}
.toolbar-panel {
  min-height: 0;
  /* Avoid a scroll container that focus restoration could scroll. */
  overflow: clip;
}
.toolbar-collapsed:not(:hover):not(:focus-within) .toolbar-panel {
  visibility: hidden;
}
.toolbar-controls {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 16px;
  padding: 16px;
}
@media (prefers-reduced-motion: reduce) {
  .toolbar-wrap {
    transition: none;
  }
}
@media (max-width: 1023px) {
  .chat-page {
    height: calc(100dvh - 50px);
    min-height: 0 !important;
  }
  .toolbar-wrap {
    max-height: 55dvh;
    overflow-y: auto;
    padding-top: 0;
  }
  .toolbar-controls {
    align-items: stretch;
    flex-direction: column;
    gap: 12px;
    padding: 12px;
  }
  .toolbar-controls > :deep(.q-field),
  .toolbar-controls > * {
    max-width: 100% !important;
    min-width: 0 !important;
    width: 100% !important;
  }
  .web-search-control {
    white-space: normal;
  }
  .bubble {
    max-width: 92%;
  }
  .chat-window {
    padding: 8px;
  }
  .user,
  .assistant {
    margin-top: 16px;
    margin-bottom: 16px;
  }
  .input-bar {
    padding-bottom: env(safe-area-inset-bottom);
  }
  .message-input {
    min-width: 0;
    width: 100%;
  }
  .welcome-video {
    max-width: 70vw;
  }
}
.web-search-control {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  gap: 12px;
  white-space: nowrap;
}
.web-search-field {
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.web-search-field > span {
  line-height: 12px;
  text-align: center;
}
.web-search-query-count {
  min-width: 100px;
  padding: 0 10px;
}
.web-search-time-range {
  min-width: 140px;
  padding: 0 10px;
}
.web-search-date {
  min-width: 145px;
  padding: 0 10px;
}
.web-search-mode {
  width: 90px;
  margin: 0 5px;
}
.web-search-level {
  width: 120px;
  margin: 0 10px;
}
.web-search-level-options {
  display: flex;
  justify-content: space-between;
}
.web-search-level-options > button {
  padding: 0;
  border: 0;
  background: transparent;
  color: inherit;
  font-family: inherit;
  cursor: pointer;
}
.web-search-level-options > button:focus-visible {
  outline: 2px solid var(--q-primary);
  outline-offset: 2px;
}
.web-search-budget-table {
  border-spacing: 0;
  font-family: monospace;
}
.web-search-budget-table td:last-child {
  padding-left: 16px;
  text-align: right;
}
.web-search-control :deep(.q-btn) {
  font-size: 10px;
  min-height: 22px;
  padding: 0 12px;
}
.web-search-control :deep(.q-btn__content) {
  line-height: 1;
}
.chat-window {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  scrollbar-width: thin;
  scrollbar-color: var(--border) transparent;
}
.chat-window::-webkit-scrollbar {
  width: 10px;
}
.chat-window::-webkit-scrollbar-track {
  background: transparent;
}
.chat-window::-webkit-scrollbar-thumb {
  background: var(--border);
  border-radius: 999px;
  border: 2px solid transparent;
  background-clip: padding-box;
}
.chat-window::-webkit-scrollbar-thumb:hover {
  background: var(--text-subtle);
}
.bubble {
  color: var(--text);
  max-width: 60%;
  line-height: 1.5;
  border-radius: 5px;
  position: relative;
}
.message-images {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-bottom: 6px;
}
.message-pdfs {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  margin-bottom: 8px;
}
.message-image {
  max-width: 220px;
  max-height: 220px;
  border-radius: 6px;
  cursor: pointer;
  display: block;
}
.message-footer {
  display: flex;
  align-items: center;
  justify-content: flex-start;
  margin-top: 8px;
  padding-top: 4px;
}
.message-stats {
  margin-left: 8px;
  font-size: 0.75rem;
  opacity: 0.55;
  white-space: nowrap;
}
.message-metadata {
  margin-left: 8px;
  font-size: 0.75rem;
  opacity: 0.55;
  white-space: nowrap;
}
.web-research-progress {
  color: var(--text-subtle);
}
.web-sources {
  max-width: 100%;
}
.web-source-card a {
  overflow-wrap: anywhere;
}
.pi-segments {
  display: flex;
  flex-direction: column;
  gap: 0;
}
.pi-segment-mid {
  color: var(--text-subtle);
  font-size: 0.9em;
}
.pi-segment-final {
  /* full styling - inherits from parent bubble */
}
.pi-segment-divider {
  padding: 4px 0;
  border-top: 1px solid var(--border-subtle, rgba(128, 128, 128, 0.2));
}
.pi-activity {
  display: flex;
  align-items: center;
  line-height: 1.4;
}
.failed-message {
  display: flex;
  align-items: center;
}
.copy-btn {
  opacity: 0.6;
  transition: opacity 0.2s;
}
.copy-btn:hover {
  opacity: 1;
}
.edit-btn {
  opacity: 0.6;
  transition: opacity 0.2s;
}
.edit-btn:hover {
  opacity: 1;
}
.user {
  background: var(--bubble-user);
  color: var(--text-user);
  margin: 40px 5px 40px auto;
  justify-content: start;
  align-items: center;
  padding: 15px 25px;
}
p {
  margin: 0 !important;
  margin-bottom: 0 !important;
}
.thinking-header {
  background-color: #f5f5f5;
  border-left: 3px solid #2196F3;
  font-size: 0.9em;
  opacity: 0.8;
}
.thinking-content {
  background-color: #201d12;
  font-family: monospace;
  font-size: 0.85em;
  color: #c7c7c7;
  border-radius: 3px;
}
.thinking-content code {
  background-color: #2a271a !important;
}
.thinking-raw {
  white-space: pre-wrap;
  font-family: monospace;
  font-size: 0.85em;
  color: #c7c7c7;
  margin: 0;
}
.assistant {
  box-shadow: 0 1px 3px rgba(0,0,0,0.05);
  margin: 40px auto;
  max-width: 900px;
}
.input-bar {
  border-top: 1px solid var(--border);
}
.input-centered {
  border-top: none;
  justify-content: center;
}
.input-bar-centered {
  margin-bottom: auto;
}
.message-input {
  max-width: 900px;
}
.context-usage {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 0 16px;
}
.message-input :deep(.q-field__control) {
  border-radius: 25px;
}
.message-input :deep(.q-field__control textarea) {
  font-size: 16px;
}
.message-input :deep(.q-field__control:after) {
  display: none;
}
.message-input :deep(.q-field__control:before) {
  display: none;
}
/* Opaque backdrop so the video's screen blend still works while a dialog is open. */
.new-chat-welcome {
  text-align: center;
  background: var(--page-bg);
}
.welcome-video {
  width: 280px;
  height: auto;
  mix-blend-mode: screen;
}
.assistant :deep(.code-block-wrap) {
  margin: 10px 0;
}
.assistant :deep(.code-block-header) {
  align-items: center;
  display: flex;
  font-family: monospace;
  font-size: 0.75em;
  justify-content: space-between;
  margin-bottom: -8px;
  padding: 0 5px;
}
.assistant :deep(.code-lang-label) {
  opacity: 0.75;
  text-transform: lowercase;
}
.assistant :deep(.code-copy-btn) {
  background: none;
  border: none;
  color: inherit;
  cursor: pointer;
  display: inline-flex;
  font: inherit;
  line-height: 1;
  opacity: 0.8;
  padding: 0;
}
.assistant :deep(.code-copy-btn .material-icons) {
  font-size: 1em;
}
.assistant :deep(.code-copy-btn:disabled) {
  cursor: default;
  opacity: 0.6;
}
.assistant pre {
  background: var(--bubble-ai);
  padding: 8px 10px;
  border-radius: 6px;
  overflow-x: auto;
  font-family: monospace;
  font-size: 0.9em;
}
.assistant :deep(.code-block-wrap pre) {
  scrollbar-width: thin;
  scrollbar-color: var(--border) var(--bubble-ai);
}
.assistant :deep(.code-block-wrap pre::-webkit-scrollbar) {
  height: 10px;
  width: 10px;
}
.assistant :deep(.code-block-wrap pre::-webkit-scrollbar-track) {
  background: var(--bubble-ai);
}
.assistant :deep(.code-block-wrap pre::-webkit-scrollbar-thumb) {
  background: var(--border);
  border: 2px solid var(--bubble-ai);
  border-radius: 999px;
}
.assistant code {
  background: #f6f8fa;
  padding: 2px 4px;
  border-radius: 4px;
}
.loading-placeholder {
  min-height: 40px;
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: flex-start;
}
.typing-indicator {
  display: flex;
  align-items: center;
  gap: 6px;
}
.typing-indicator .dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background-color: #1976d2;
  opacity: 0.4;
  animation: pulse 1.4s infinite ease-in-out;
}
.typing-indicator .dot:nth-child(1) {
  animation-delay: 0s;
}
.typing-indicator .dot:nth-child(2) {
  animation-delay: 0.2s;
}
.typing-indicator .dot:nth-child(3) {
  animation-delay: 0.4s;
}
.edit-message {
  background-color: #555550;
  color: #1c1c1c !important;
  border-radius: 5px;
  padding: 10px;
}
@keyframes pulse {
  0%, 60%, 100% {
    opacity: 0.4;
    transform: scale(1);
  }
  30% {
    opacity: 1;
    transform: scale(1.2);
  }
}
</style>
