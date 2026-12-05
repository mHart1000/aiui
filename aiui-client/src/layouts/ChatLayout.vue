<template>
  <q-layout view="hHh LpR fFf">
    <q-header v-if="$q.screen.lt.md" class="mobile-header bg-panel">
      <q-toolbar>
        <q-btn flat round dense icon="menu" aria-label="Open conversations" @click="drawerOpen = true" />
        <q-toolbar-title>AIUI</q-toolbar-title>
        <q-btn flat round dense icon="add" aria-label="New chat" @click="newChat()" />
        <q-btn flat round dense icon="tune" aria-label="Chat settings" @click="toggleMobileSettings" />
      </q-toolbar>
    </q-header>

    <q-drawer v-model="drawerOpen" show-if-above :width="sidebarWidth" class="bg-panel">
      <q-scroll-area
        class="drawer-scroll"
        :thumb-style="scrollThumbStyle"
        :bar-style="scrollBarStyle"
      >
        <div class="drawer-content q-pa-md column justify-between full-height">
          <div>
            <q-btn
              flat
              icon="add"
              label="New Chat"
              class="full-width q-mb-sm"
              @click="newChat()"
            />
            <q-btn
              flat
              icon="folder"
              label="Knowledge"
              class="full-width q-mb-sm"
              @click="knowledgeOpen = true"
            />
            <q-btn
              v-if="!searchActive"
              flat
              icon="search"
              label="Search"
              class="full-width q-mb-md"
              @click="openSearch"
            />
            <q-input
              v-else
              ref="searchInput"
              v-model="searchQuery"
              dense
              outlined
              clearable
              placeholder="Search conversations"
              class="search-input q-mb-md"
              @keyup.esc="closeSearch"
              @blur="onSearchBlur"
            >
              <template #prepend>
                <q-icon name="search" />
              </template>
            </q-input>
            <q-list ref="conversationList" dense class="conversation-list">
              <q-item class="q-pl-md q-mb-sm">
                <q-item-section>
                  <div class="row items-center">
                    <span class="text-subtitle2">Projects</span>
                    <q-space />
                    <q-btn flat round dense icon="add" aria-label="New project" @click="editProject()" />
                  </div>
                </q-item-section>
              </q-item>
              <template v-for="group in conversationGroups" :key="group.key">
                <q-separator v-if="group.key === 'unfiled' && projects.length && group.conversations.length" class="q-my-md q-mx-xl" />
                <ConversationGroup
                  ref="conversationGroupComponents"
                  :group="group"
                  :title-max-width="titleMaxWidth"
                  :searching="!!searchQuery.trim()"
                  :project-names="projectNames"
                  :projects="projects"
                  :action-conversation-id="actionConversationId"
                  @new-chat="newChat"
                  @edit-project="editProject"
                  @delete-project="projectToDelete = $event"
                  @move="moveConversation"
                  @remove-from-project="removeFromProject"
                  @rename="openRename"
                  @duplicate="duplicateConversation"
                  @delete-conversation="openDelete"
                />
              </template>
            </q-list>
          </div>
          <div class="column items-center">
            <q-btn label="Sign Out" color="primary" @click="logout" />
            <q-btn @click="toggleDark" label="Toggle Dark" />
          </div>
        </div>
      </q-scroll-area>
    </q-drawer>

    <div
      v-if="$q.screen.gt.sm"
      class="drawer-resizer"
      :style="{ left: (sidebarWidth - 6) + 'px' }"
      @mousedown="startResize"
      @dblclick="resetWidth"
    ></div>

    <q-page-container>
      <router-view v-slot="{ Component }">
        <component :is="Component" ref="page" />
      </router-view>
    </q-page-container>

    <q-dialog v-model="projectEditorOpen" persistent>
      <q-card class="responsive-dialog" style="width: 520px">
        <q-card-section class="text-h6">{{ editingProjectId ? 'Edit project' : 'New project' }}</q-card-section>
        <q-card-section class="q-gutter-md">
          <q-input v-model="projectDraft.name" outlined autofocus label="Project name" :maxlength="projectLimits.name" counter />
          <q-input v-model="projectDraft.description" outlined type="textarea" label="Project description" :maxlength="projectLimits.description" counter hint="Shared with every conversation in this project on subsequent turns." />
          <q-file
            v-model="projectContextFiles"
            outlined
            clearable
            multiple
            append
            use-chips
            accept="image/png,image/jpeg,image/webp,.pdf,.txt,.md,.markdown,.docx,.json"
            label="Add project context files"
            :max-file-size="projectLimits.context_file_bytes"
            hint="Added to the first message of each new conversation. Images, PDF, TXT, Markdown, DOCX, or JSON."
            @rejected="onProjectContextFileRejected"
          >
            <template #prepend><q-icon name="attach_file" /></template>
          </q-file>
          <div v-for="file in retainedProjectContextFiles" :key="file.id" class="row items-center no-wrap q-gutter-sm">
            <q-chip :icon="file.image ? 'image' : 'description'" class="ellipsis">{{ file.filename }}</q-chip>
            <q-btn flat round dense color="negative" icon="delete" :aria-label="`Remove ${file.filename}`" :disable="savingProject" @click="markProjectContextFileForRemoval(file.id)" />
          </div>
          <q-checkbox v-model="projectDraft.pi_mode" label="Pi mode" @update:model-value="loadPiModels" />
          <q-input v-if="projectDraft.pi_mode" v-model="projectDraft.repo_path" outlined icon="folder" label="Repo path" hint="Local directory Pi can inspect for this project."
            placeholder="/home/user/dev/myproject" />
          <q-select
            v-if="projectDraft.pi_mode"
            v-model="projectDraft.pi_model"
            :options="piModels"
            :loading="loadingPiModels"
            outlined
            clearable
            label="Pi model"
            hint="Choose a model loaded by llama.cpp. Leave empty to use Pi's default."
          >
            <template #prepend><q-icon name="memory" /></template>
          </q-select>
          <q-btn outline icon="extension" :label="`Project skills (${projectDraft.skill_ids.length})`" :disable="savingProject" @click="projectSkillsOpen = true" />
          <div v-if="projectError" class="text-negative" role="alert">{{ projectError }}</div>
        </q-card-section>
        <q-card-actions align="right">
          <q-btn flat label="Cancel" :disable="savingProject" v-close-popup />
          <q-btn color="primary" label="Save" :loading="savingProject" :disable="!projectDraft.name.trim() || (projectDraft.pi_mode && !projectDraft.repo_path.trim())" @click="saveProject" />
        </q-card-actions>
      </q-card>
    </q-dialog>
    <SkillsDialog
      v-model="projectSkillsOpen"
      project-mode
      :active-ids="projectDraft.skill_ids"
      @update:active-ids="projectDraft.skill_ids = $event"
    />
    <q-dialog :model-value="!!projectToDelete" @update:model-value="value => { if (!value) projectToDelete = null }" persistent>
      <q-card class="responsive-dialog" style="width: 400px">
        <q-card-section class="text-h6">Delete project?</q-card-section>
        <q-card-section>Delete “{{ projectToDelete?.name }}”, its description, and its context files? Its conversations will be kept.</q-card-section>
        <q-card-actions align="right">
          <q-btn flat label="Cancel" :disable="savingProject" @click="projectToDelete = null" />
          <q-btn label="Delete" :loading="savingProject" @click="deleteProject" />
        </q-card-actions>
      </q-card>
    </q-dialog>
    <RagKnowledgeDialog v-model="knowledgeOpen" />

    <q-dialog v-model="renameOpen" @hide="renameConversation = null">
      <q-card class="responsive-dialog" style="width: 360px">
        <q-card-section class="text-h6">Rename conversation</q-card-section>
        <q-card-section>
          <q-input
            ref="renameInput"
            v-model="renameTitle"
            autofocus
            dense
            outlined
            label="Title"
            @keyup.enter="saveRename"
          />
        </q-card-section>
        <q-card-actions align="right">
          <q-btn flat label="Cancel" v-close-popup />
          <q-btn color="primary" label="Rename" :loading="savingRename" :disable="!renameTitle.trim()" @click="saveRename" />
        </q-card-actions>
      </q-card>
    </q-dialog>

    <q-dialog v-model="deleteOpen" @hide="deleteConversation = null">
      <q-card class="responsive-dialog" style="width: 360px">
        <q-card-section class="text-h6">Delete conversation?</q-card-section>
        <q-card-section>
          “{{ deleteConversation?.title }}” and all of its messages will be permanently deleted.
        </q-card-section>
        <q-card-actions align="right">
          <q-btn flat label="Cancel" v-close-popup />
          <q-btn label="Delete" :loading="deletingConversation" @click="confirmDelete" />
        </q-card-actions>
      </q-card>
    </q-dialog>
  </q-layout>
</template>

<script>
import { Dark } from 'quasar'
import { api } from 'src/boot/axios'
import RagKnowledgeDialog from 'components/RagKnowledgeDialog.vue'
import ConversationGroup from 'components/ConversationGroup.vue'
import SkillsDialog from 'components/SkillsDialog.vue'

const TITLE_REFRESH_INTERVAL_MS = 2000

export default {
  name: 'ChatLayout',
  components: { RagKnowledgeDialog, ConversationGroup, SkillsDialog },
  provide() {
    return {
      getProjectName: (id) => this.projects.find(project => project.id === id)?.name || '',
      getProjectSkillIds: (conversationId) => {
        const projectId = conversationId
          ? this.conversations.find(c => String(c.id) === String(conversationId))?.project_id
          : Number(this.$route.query.project)
        return this.projects.find(project => project.id === projectId)?.skill_ids || []
      },
      refreshConversations: (pendingTitleId) => {
        if (pendingTitleId) this.pendingTitleId = pendingTitleId
        return this.getUserConversations()
      }
    }
  },
  data: () => ({
    conversations: [],
    drawerOpen: false,
    projects: [],
    projectLimits: {},
    projectEditorOpen: false,
    editingProjectId: null,
    projectDraft: { name: '', description: '', pi_mode: false, repo_path: '', pi_model: '', skill_ids: [], context_files: [] },
    projectContextFiles: [],
    removedProjectContextFileIds: [],
    piModels: [],
    loadingPiModels: false,
    projectSkillsOpen: false,
    projectError: '',
    savingProject: false,
    projectToDelete: null,
    pendingTitleId: null,
    titleRefreshTimer: null,
    disposed: false,
    knowledgeOpen: false,
    searchActive: false,
    searchQuery: '',
    searchResults: [],
    renameOpen: false,
    renameConversation: null,
    renameTitle: '',
    savingRename: false,
    deleteOpen: false,
    deleteConversation: null,
    deletingConversation: false,
    actionConversationId: null,
    sidebarWidth: 280,
    resizeOffset: 0,
    scrollThumbStyle: {
      borderRadius: '5px',
      backgroundColor: '#4c4b4b',
      width: '15px',
      opacity: 0.7
    },
    scrollBarStyle: {
      right: '2px',
      borderRadius: '5px',
      backgroundColor: 'var(--border, #9e9e9e)',
      width: '12px',
      opacity: 0.8
    }
  }),
  computed: {
    retainedProjectContextFiles () {
      return this.projectDraft.context_files.filter(file => !this.removedProjectContextFileIds.includes(file.id))
    },
    projectNames () {
      return Object.fromEntries(this.projects.map(project => [project.id, project.name]))
    },
    conversationGroups () {
      if (this.searchQuery.trim()) return [{ key: 'search', conversations: this.searchResults }]
      return [
        ...this.projects.map(project => ({ key: project.id, project, conversations: this.conversations.filter(c => c.project_id === project.id) })),
        { key: 'unfiled', conversations: this.conversations.filter(c => !c.project_id) }
      ]
    },
    titleMaxWidth () {
      return `${this.sidebarWidth - 40}px`
    }
  },
  watch: {
    '$route.fullPath'() {
      if (this.$q.screen.lt.md) this.drawerOpen = false
    },
    '$route.params.id' () {
      this.expandActiveConversation()
    },
    searchQuery () {
      clearTimeout(this.searchTimer)
      this.searchTimer = setTimeout(this.runSearch, 200)
    }
  },
  mounted() {
    this.getUserConversations()
    this.getProjects()
    this.$watch(() => [this.$route.params.id, this.conversationGroups], ([id]) => {
      const list = this.$refs.conversationList.$el
      list.querySelector('[aria-current="page"]')?.removeAttribute('aria-current')
      list.querySelector(`[data-conversation-id="${CSS.escape(String(id))}"]`)?.setAttribute('aria-current', 'page')
    }, { immediate: true, flush: 'post' })
  },
  beforeUnmount() {
    this.disposed = true
    clearTimeout(this.titleRefreshTimer)
    clearTimeout(this.searchTimer)
    document.removeEventListener('mousemove', this.onResize)
    document.removeEventListener('mouseup', this.stopResize)
    document.body.classList.remove('drawer-resizing')
  },
  methods: {
    async getProjects() {
      const { data } = await api.get('/api/projects')
      this.projects = data.projects
      this.projectLimits = data.limits
    },
    expandProject(projectId) {
      this.$refs.conversationGroupComponents?.find(component => component.group.project?.id === projectId)?.expand()
    },
    expandActiveConversation () {
      const id = this.$route.params.id
      if (!id) return
      const group = this.conversationGroups.find(g => g.project && g.conversations.some(c => c.id === Number(id)))
      if (group) this.expandProject(group.project.id)
    },
    newChat(projectId = null) {
      if (this.$q.screen.lt.md) this.drawerOpen = false
      return this.$router.push({ path: '/chat', query: projectId ? { project: projectId } : {} })
    },
    toggleMobileSettings() {
      this.$refs.page?.toggleMobileSettings?.()
    },
    editProject(project = null) {
      this.editingProjectId = project?.id || null
      this.projectDraft = { name: project?.name || '', description: project?.description || '', pi_mode: Boolean(project?.pi_mode), repo_path: project?.repo_path || '', pi_model: project?.pi_model || '', skill_ids: [...(project?.skill_ids || [])], context_files: [...(project?.context_files || [])] }
      this.projectContextFiles = []
      this.removedProjectContextFileIds = []
      this.projectError = ''
      this.projectEditorOpen = true
      if (this.projectDraft.pi_mode) this.loadPiModels(true)
    },
    async loadPiModels(enabled) {
      if (!enabled || this.loadingPiModels) return
      this.loadingPiModels = true
      try {
        const { data } = await api.get('/api/models/llama_context')
        this.piModels = data.models
      } catch (error) {
        console.error('Unable to load llama.cpp models:', error)
      } finally {
        this.loadingPiModels = false
      }
    },
    async saveProject() {
      if (this.savingProject || !this.projectDraft.name.trim()) return
      this.savingProject = true
      this.projectError = ''
      try {
        const payload = new FormData()
        payload.append('project[name]', this.projectDraft.name)
        payload.append('project[description]', this.projectDraft.description)
        payload.append('project[pi_mode]', String(this.projectDraft.pi_mode))
        payload.append('project[repo_path]', this.projectDraft.repo_path)
        payload.append('project[pi_model]', this.projectDraft.pi_model)
        this.projectDraft.skill_ids.forEach(id => payload.append('project[skill_ids][]', id))
        if (!this.projectDraft.skill_ids.length) payload.append('project[skill_ids][]', '')
        this.projectContextFiles.forEach(file => payload.append('project[context_files][]', file))
        this.removedProjectContextFileIds.forEach(id => payload.append('project[remove_context_file_ids][]', id))
if (this.editingProjectId) await api.patch(`/api/projects/${this.editingProjectId}`, payload, { headers: { 'Content-Type': 'multipart/form-data' } })
        else await api.post('/api/projects', payload, { headers: { 'Content-Type': 'multipart/form-data' } })
        await this.getProjects()
        this.projectEditorOpen = false
      } catch (error) {
        if (error.response?.status !== 422) throw error
        console.error('Project validation failed:', error)
        this.projectError = error.response.data.errors.join(', ')
      } finally {
        this.savingProject = false
      }
    },
    onProjectContextFileRejected() {
      this.projectError = `Project files must be one of the supported formats and no larger than ${Math.round(this.projectLimits.context_file_bytes / 1024 / 1024)} MiB.`
    },
    markProjectContextFileForRemoval(id) {
      this.removedProjectContextFileIds.push(id)
    },
    async deleteProject() {
      if (this.savingProject || !this.projectToDelete) return
      this.savingProject = true
      try {
        const id = this.projectToDelete.id
        await api.delete(`/api/projects/${id}`)
        this.projectToDelete = null
        await Promise.all([this.getProjects(), this.getUserConversations()])
        this.runSearch()
        if (String(this.$route.query.project) === String(id)) await this.$router.replace({ path: this.$route.path })
      } finally {
        this.savingProject = false
      }
    },
    async removeFromProject(conversation) {
      if (!conversation.project_id || this.actionConversationId !== null) return

      this.actionConversationId = conversation.id
      try {
        const { data } = await api.patch(`/api/conversations/${conversation.id}`, { conversation: { project_id: null } })
        this.replaceConversation(data)
      } finally {
        this.actionConversationId = null
      }
    },
    async moveConversation(conversation, projectId) {
      if (this.actionConversationId !== null || !projectId || conversation.project_id === projectId) return
      this.actionConversationId = conversation.id
      try {
        const { data } = await api.patch(`/api/conversations/${conversation.id}`, { conversation: { project_id: projectId } })
        this.replaceConversation(data)
        if (data.project_id) this.expandProject(data.project_id)
      } finally {
        this.actionConversationId = null
      }
    },
    toggleDark() {
      Dark.toggle();
    },
    openSearch() {
      this.searchActive = true
      this.$nextTick(() => this.$refs.searchInput?.focus())
    },
    closeSearch() {
      this.searchQuery = ''
      this.searchResults = []
      this.searchActive = false
    },
    runSearch() {
      const q = this.searchQuery?.trim()
      if (!q) {
        this.searchResults = []
        return
      }
      api.get('/api/conversations/search', { params: { q } })
        .then(response => {
          if (this.searchQuery?.trim() === q) this.searchResults = response.data
        })
        .catch(error => console.error('Error searching conversations:', error))
    },
    onSearchBlur() {
      if (!this.searchQuery?.trim()) this.closeSearch()
    },
    logout() {
      localStorage.removeItem('jwt')
      this.$router.replace('/login')
    },
    getUserConversations() {
      clearTimeout(this.titleRefreshTimer)
      console.log('Fetching user conversations...')
      return api.get('/api/conversations')
        .then(response => {
          this.conversations = response.data.sort((a, b) => new Date(b.updated_at) - new Date(a.updated_at))
          this.expandActiveConversation()
          const pending = this.conversations.find(c => String(c.id) === String(this.pendingTitleId))
          if (pending && (!pending.title || pending.title === 'New Chat') && !this.disposed) {
            this.titleRefreshTimer = setTimeout(() => {
              this.getUserConversations().catch(error => {
                console.error('Error refreshing conversation title:', error)
                this.$q.notify({ type: 'negative', message: 'Title refresh failed. Reload to retry.' })
              })
            }, TITLE_REFRESH_INTERVAL_MS)
          } else {
            this.pendingTitleId = null
          }
        })
    },
    replaceConversation(updated) {
      const replace = conversation => conversation.id === updated.id
        ? { ...conversation, ...updated }
        : conversation
      this.conversations = this.conversations.map(replace)
      this.searchResults = this.searchResults.map(replace)
    },
    removeConversation(id) {
      this.conversations = this.conversations.filter(conversation => conversation.id !== id)
      this.searchResults = this.searchResults.filter(conversation => conversation.id !== id)
    },
    openRename(conversation) {
      this.renameConversation = conversation
      this.renameTitle = conversation.title
      this.renameOpen = true
    },
    async saveRename() {
      const title = this.renameTitle.trim()
      if (!title || !this.renameConversation || this.savingRename) return

      this.savingRename = true
      try {
        const response = await api.patch(`/api/conversations/${this.renameConversation.id}`, {
          conversation: { title }
        })
        this.replaceConversation(response.data)
        this.renameOpen = false
      } finally {
        this.savingRename = false
      }
    },
    async duplicateConversation(conversation) {
      if (this.actionConversationId !== null) return

      this.actionConversationId = conversation.id
      try {
        const response = await api.post(`/api/conversations/${conversation.id}/duplicate`)
        await this.getUserConversations()
        await this.$router.push(`/chat/${response.data.id}`)
      } finally {
        this.actionConversationId = null
      }
    },
    openDelete(conversation) {
      this.deleteConversation = conversation
      this.deleteOpen = true
    },
    async confirmDelete() {
      if (!this.deleteConversation || this.deletingConversation) return

      const id = this.deleteConversation.id
      this.deletingConversation = true
      try {
        await api.delete(`/api/conversations/${id}`)
        this.removeConversation(id)
        this.deleteOpen = false
        if (String(this.$route.params.id) === String(id)) await this.$router.push('/chat')
      } finally {
        this.deletingConversation = false
      }
    },
    clampWidth(w) {
      return Math.min(500, Math.max(200, w))
    },
    startResize(e) {
      this.resizeOffset = this.sidebarWidth - e.clientX
      document.addEventListener('mousemove', this.onResize)
      document.addEventListener('mouseup', this.stopResize)
      document.body.classList.add('drawer-resizing')
    },
    onResize(e) {
      this.sidebarWidth = this.clampWidth(e.clientX + this.resizeOffset)
    },
    stopResize() {
      document.removeEventListener('mousemove', this.onResize)
      document.removeEventListener('mouseup', this.stopResize)
      document.body.classList.remove('drawer-resizing')
    },
    resetWidth() {
      this.sidebarWidth = 280
    }
  }
}
</script>
<style scoped>
.drawer-content {
  min-width: 0;
  overflow-x: hidden;
}
/* Pull the list out of the container's q-pa-md so rows span the full drawer width. */
.conversation-list {
  margin: 0 -14px 0 -16px;
}
.mobile-header {
  color: var(--text);
}
.responsive-dialog {
  max-height: 90dvh;
  max-width: 92vw;
  overflow-y: auto;
}
.search-input {
  width: calc(100% - 14px);
}
.drawer-scroll {
  position: absolute;
  top: 0;
  left: 0;
  bottom: 0;
  right: 2px;
}
.drawer-resizer {
  position: absolute;
  top: 0;
  bottom: 0;
  width: 14px;
  cursor: ew-resize;
  z-index: 2001;
}
/* Only the 6px edge strip shows; the rest is an invisible, forgiving hit area. */
.drawer-resizer::before {
  content: '';
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  width: 6px;
  background-color: transparent;
  transition: background-color 0.15s;
}
.drawer-resizer:hover::before {
  background-color: var(--border, rgba(127, 127, 127, 0.4));
}
</style>

<style>
/*  disable drawer/page transitions so resize follows the
   cursor, and force the resize cursor + block text selection page-wide. */
body.drawer-resizing {
  cursor: ew-resize;
  user-select: none;
}
body.drawer-resizing .q-drawer,
body.drawer-resizing .q-drawer__content,
body.drawer-resizing .q-page-container {
  transition: none !important;
}
</style>
