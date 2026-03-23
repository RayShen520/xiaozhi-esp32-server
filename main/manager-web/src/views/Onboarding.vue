<template>
  <div class="onboarding-wrap">
    <!-- 顶部 Logo + 步骤进度 -->
    <div class="onboarding-header">
      <div class="header-logo">
        <img src="@/assets/xiaozhi-logo.png" alt="logo" />
        <span class="brand">小智</span>
      </div>
      <div class="header-right">
        <span class="step-badge">{{ displayStepCurrent }} / {{ displayStepTotal }}</span>
        <div class="account-pill">
          <img src="@/assets/home/avatar.png" alt="avatar" class="account-avatar" />
          <div class="account-meta">
            <span class="account-label">当前账号</span>
            <span class="account-name">{{ displayUsername }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- 进度条 -->
    <div class="progress-track">
      <div class="progress-fill" :style="{ width: progressPercent + '%' }"></div>
    </div>

    <!-- 步骤内容区 -->
    <div class="onboarding-body">

      <!-- ── Step 1: 选择创建新Agent或选择现有Agent ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 1" key="s1" class="step-panel">
          <div class="step-icon">🤖</div>
          
          <!-- 模式选择 -->
          <div v-if="!selectMode" class="mode-selector">
            <p class="step-kicker">第 1 步 · 遇见你的娃娃</p>
            <h2 class="step-title">先选择你的 AI 娃娃</h2>
            <p class="step-desc">新建一个陪伴娃娃，或继续培养已有娃娃</p>
            
            <div class="mode-grid">
              <div class="mode-card" @click="selectMode = 'new'">
                <div class="mode-icon">✨</div>
                <div class="mode-title">第一次创建娃娃</div>
                <div class="mode-subtitle">从 0 开始建立你的专属 AI 娃娃</div>
              </div>
              
              <div class="mode-card" @click="loadExistingAgents">
                <div class="mode-icon">⚙️</div>
                <div class="mode-title">继续培养我的娃娃</div>
                <div class="mode-subtitle">继续调整已有娃娃的人设、声音和设备</div>
              </div>
            </div>
          </div>

          <!-- 创建新 Agent -->
          <div v-else-if="selectMode === 'new'" class="mode-detail-panel">
            <p class="step-kicker">第 1 步 · 新建娃娃</p>
            <h2 class="step-title">给你的娃娃取个名字</h2>
            <p class="step-desc">这是你们关系的起点，后续随时可以修改</p>
            <el-input
              v-model="agentName"
              placeholder="小智"
              class="main-input"
              maxlength="20"
              show-word-limit
              size="large"
            />
            <div style="display: flex; gap: 10px; margin-top: 20px;">
              <el-button type="primary" class="btn-next flex-1" :loading="loading" @click="handleStep1Create">
                创建并继续
              </el-button>
              <el-button class="flex-1" @click="selectMode = null">返回选择</el-button>
            </div>
          </div>

          <!-- 选择现有 Agent -->
          <div v-else-if="selectMode === 'existing'" class="mode-detail-panel">
            <p class="step-kicker">第 1 步 · 继续成长</p>
            <h2 class="step-title">选择要继续培养的娃娃</h2>
            <p class="step-desc">你正在进入已有娃娃的成长配置</p>
            <div v-if="existingAgents.length === 0" class="empty-state">
              <p style="color: #999;">暂无现有伙伴</p>
            </div>
            <div v-else class="agent-list">
              <div
                v-for="agent in existingAgents"
                :key="agent.id || agent.agentId"
                class="agent-item"
                :class="{ active: isAgentSelected(agent) }"
                @click="selectExistingAgent(agent)"
              >
                <div class="agent-avatar">🤖</div>
                <div class="agent-meta">
                  <div class="agent-name">{{ agent.agentName || agent.name || '未命名伙伴' }}</div>
                  <div class="agent-status-row">
                    <span class="agent-status" :class="agent.deviceCount > 0 ? 'bound' : 'unbound'">
                      {{ agent.deviceCount > 0 ? `已绑定 ${agent.deviceCount} 台设备` : '未绑定设备' }}
                    </span>
                  </div>
                </div>
                <span class="agent-check" :class="{ active: isAgentSelected(agent) }"></span>
              </div>
            </div>
            <div style="display: flex; gap: 10px; margin-top: 20px;">
              <el-button type="primary" class="btn-next flex-1" :loading="loading" :disabled="!canContinueWithExisting" @click="handleStep1Existing">
                选择并继续
              </el-button>
              <el-button class="flex-1" @click="selectMode = null">返回选择</el-button>
            </div>
          </div>
        </div>
      </transition>

      <!-- ── Step 2: 个性设置 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 2" key="s2" class="step-panel">
          <template v-if="showExistingActionStep">
            <div class="step-icon">🧸</div>
            <p class="step-kicker">第 2 步 · 继续培养</p>
            <h2 class="step-title">你想先调整哪一部分？</h2>
            <p class="step-desc">这个娃娃已经绑定过设备，你可以直接修改配置，也可以补充绑定新设备</p>

            <div class="existing-summary-card">
              <div class="summary-emoji">🤖</div>
              <div class="summary-text">
                <div class="summary-main">{{ agentName }}</div>
                <div class="summary-sub">{{ existingFlowSummary }}</div>
              </div>
            </div>

            <div class="action-grid">
              <div class="action-card" @click="startExistingAction('persona')">
                <div class="action-icon">👤</div>
                <div class="action-title">让娃娃更懂你</div>
                <div class="action-desc">调整昵称、性格和陪伴偏好</div>
              </div>
              <div class="action-card" @click="startExistingAction('voice')">
                <div class="action-icon">🎙️</div>
                <div class="action-title">换一个喜欢的声音</div>
                <div class="action-desc">让娃娃用更贴近你的声音陪伴你</div>
              </div>
              <div class="action-card" @click="startExistingAction('bind')">
                <div class="action-icon">📡</div>
                <div class="action-title">把娃娃带到现实里</div>
                <div class="action-desc">补充绑定新的设备入口</div>
              </div>
            </div>

            <el-button class="btn-skip" @click="goHome">先回控制台</el-button>
          </template>

          <template v-else>
          <div class="step-icon">👤</div>
          <p class="step-kicker">第 2 步 · 让娃娃认识你</p>
          <h2 class="step-title">让你的 AI 娃娃更懂你</h2>
          <p class="step-desc">这些信息会影响 TA 的表达方式与陪伴体验</p>

          <div class="persona-form">
            <div class="form-row">
              <label>昵称</label>
              <el-input v-model="persona.nickname" placeholder='比如"小雷"' />
              <p class="form-help">娃娃会优先用这个称呼与你互动</p>
            </div>

            <div class="form-row">
              <label>性别</label>
              <div class="chip-group">
                <span
                  v-for="g in genderOpts" :key="g"
                  class="chip"
                  :class="{ active: persona.gender === g }"
                  @click="persona.gender = g"
                >{{ g }}</span>
              </div>
            </div>

            <div class="form-row">
              <label>年龄段</label>
              <div class="chip-group">
                <span
                  v-for="a in ageOpts" :key="a"
                  class="chip"
                  :class="{ active: persona.age === a }"
                  @click="persona.age = a"
                >{{ a }}</span>
              </div>
            </div>

            <el-collapse v-model="personaAdvancedOpen" class="persona-collapse">
              <el-collapse-item name="advanced" title="更多个性设定（可选）">
                <div class="form-row">
                  <label>星座</label>
                  <el-select v-model="persona.zodiac" placeholder="选一个" clearable style="width:100%">
                    <el-option v-for="z in zodiacOpts" :key="z" :label="z" :value="z" />
                  </el-select>
                </div>

                <div class="form-row">
                  <label>MBTI</label>
                  <el-select v-model="persona.mbti" placeholder="选一个（不确定也没关系）" clearable style="width:100%">
                    <el-option v-for="m in mbtiOpts" :key="m" :label="m" :value="m" />
                  </el-select>
                </div>

                <div class="form-row">
                  <label>职业</label>
                  <el-input v-model="persona.job" placeholder='比如"产品经理"' />
                </div>

                <div class="form-row">
                  <label>兴趣爱好</label>
                  <div class="chip-group flex-wrap">
                    <span
                      v-for="h in hobbyOpts" :key="h"
                      class="chip"
                      :class="{ active: persona.hobbies.includes(h) }"
                      @click="toggleHobby(h)"
                    >{{ h }}</span>
                  </div>
                </div>

                <div class="form-row">
                  <label>说话风格偏好</label>
                  <div class="chip-group flex-wrap">
                    <span
                      v-for="s in styleOpts" :key="s"
                      class="chip"
                      :class="{ active: persona.style === s }"
                      @click="persona.style = s"
                    >{{ s }}</span>
                  </div>
                </div>

                <div class="form-row">
                  <label>补充说明</label>
                  <el-input
                    v-model="persona.note"
                    placeholder='比如"别老催我，我慢热"'
                    type="textarea"
                    :rows="2"
                  />
                </div>
              </el-collapse-item>
            </el-collapse>
          </div>

          <el-button type="primary" class="btn-next" :loading="loading" @click="handleStep2">
            保存人设，下一步
          </el-button>
          <el-button class="btn-skip" @click="skipStep">先跳过，后续可补充</el-button>
          </template>
        </div>
      </transition>

      <!-- ── Step 3: 选音色 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 3" key="s3" class="step-panel">
          <div class="step-icon">🎙️</div>
          <p class="step-kicker">第 3 步 · 选择声音</p>
          <h2 class="step-title">选一个更有陪伴感的声音</h2>
          <p class="step-desc">声音会成为娃娃与你互动的第一印象</p>

          <div class="voice-config-header">
            <span class="voice-config-title">语音配置</span>
            <span class="voice-config-hint">先选语音引擎，再选一个音色</span>
          </div>

          <!-- TTS 平台选择 -->
          <div class="form-row voice-form-row" style="margin-bottom:12px">
            <el-select
              v-model="selectedTtsModelId"
              placeholder="选择 TTS 引擎"
              style="width:100%"
              @change="loadVoiceList"
            >
              <el-option
                v-for="p in ttsPlatformList"
                :key="p.id"
                :label="p.modelName"
                :value="p.id"
              />
            </el-select>
          </div>

          <div v-if="voiceLoading" class="loading-area">
            <i class="el-icon-loading"></i> 加载音色中…
          </div>
          <div v-else-if="voiceList.length === 0" class="empty-tip">
            暂无音色，请先在模型配置中添加
          </div>
          <div v-else class="voice-list">
            <div
              v-for="v in voiceList"
              :key="getVoiceId(v)"
              class="voice-card"
              :class="{ selected: selectedVoice && getVoiceId(selectedVoice) === getVoiceId(v) }"
              @click="selectedVoice = v"
            >
              <span class="voice-name">{{ getVoiceDisplayName(v) }}</span>
              <el-tag size="mini" v-if="selectedVoice && getVoiceId(selectedVoice) === getVoiceId(v)" type="success">已选</el-tag>
            </div>
          </div>

          <el-button type="primary" class="btn-next" :loading="loading" @click="handleStep3">
            保存声音，下一步
          </el-button>
          <el-button class="btn-skip" @click="skipStep">先用当前声音，下一步</el-button>
        </div>
      </transition>

      <!-- ── Step 4: 绑定设备（可选） ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 4" key="s4" class="step-panel">
          <div class="step-icon">📡</div>
          <p class="step-kicker">第 4 步 · 连接到现实（可选）</p>
          <h2 class="step-title">把你的娃娃连接到设备</h2>
          <p class="step-desc">输入设备播报的 6 位验证码，也可以稍后在控制台绑定</p>
          <div class="code-inputs">
            <input
              v-for="i in 6"
              :key="i"
              :ref="'code' + i"
              v-model="codeArr[i - 1]"
              class="code-box"
              maxlength="1"
              type="text"
              inputmode="numeric"
              autocomplete="off"
              @input="onCodeInput(i)"
              @keydown.delete="onCodeDelete(i)"
              @paste.prevent="onCodePaste($event)"
            />
          </div>
          <p v-if="bindError" class="error-text">{{ bindError }}</p>
          <el-button type="primary" class="btn-next" :loading="loading" @click="handleStep4">
            连接我的娃娃
          </el-button>
          <el-button class="btn-skip" @click="skipStep">稍后连接，先开始陪伴</el-button>
          <el-collapse class="hint-collapse">
            <el-collapse-item title="没看到验证码？">
              <p>1. 确认设备已接通电源并连接 Wi-Fi</p>
              <p>2. 设备开机后会自动语音播报验证码</p>
              <p>3. 没有声音请重启设备后再试</p>
            </el-collapse-item>
          </el-collapse>
        </div>
      </transition>

      <!-- ── Step 5: 完成 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 5" key="s5" class="step-panel done-panel">
          <div class="step-icon done-bounce">🎉</div>
          <p class="step-kicker">{{ completionKicker }}</p>
          <h2 class="step-title">{{ completionTitle }}</h2>
          <p class="step-desc">{{ completionDesc }}</p>
          <div v-if="!isExistingQuickEditFlow" class="growth-tip">成长进度：已完成 {{ getSetupProgressText() }} 个核心设置项</div>
          <div v-else class="growth-tip">本次修改已保存，你可以继续回到控制台调整其他内容。</div>
          <div class="summary-card">
            <div class="summary-row">
              <span class="s-label">智能体名称</span>
              <span class="s-value">{{ agentName }}</span>
            </div>
            <div class="summary-row">
              <span class="s-label">设备绑定</span>
              <span class="s-value">{{ deviceBound ? '✅ 已绑定' : '⬜ 未绑定（可稍后设置）' }}</span>
            </div>
            <div class="summary-row">
              <span class="s-label">音色</span>
              <span class="s-value">{{ selectedVoice ? getVoiceDisplayName(selectedVoice) : '保持当前/默认' }}</span>
            </div>
            <div v-if="isExistingQuickEditFlow" class="summary-row">
              <span class="s-label">本次操作</span>
              <span class="s-value">{{ existingActionLabel }}</span>
            </div>
          </div>
          <el-button type="primary" class="btn-next" @click="goHome">{{ completionButtonText }}</el-button>
        </div>
      </transition>

    </div><!-- /onboarding-body -->
  </div>
</template>

<script>
import Api from '@/apis/api'
import userApi from '@/apis/module/user'

export default {
  name: 'Onboarding',

  computed: {
    canContinueWithExisting() {
      return String(this.selectedExistingAgent || '').trim().length > 0
    },

    currentAgentDeviceCount() {
      const selected = this.existingAgents.find((agent) => String(agent.id || agent.agentId || '') === String(this.agentId || ''))
      return selected && selected.deviceCount ? selected.deviceCount : 0
    },

    isExistingQuickEditFlow() {
      return this.userFlowType === 'existing' && ['persona', 'voice', 'bind'].includes(this.selectedAction)
    },

    displayStepTotal() {
      if (this.userFlowType === 'existing' && this.selectedAction === 'persona') {
        return 3
      }
      if (this.userFlowType === 'existing' && this.selectedAction === 'voice') {
        return 3
      }
      if (this.userFlowType === 'existing' && this.selectedAction === 'bind') {
        return 4
      }
      if (this.userFlowType === 'existing' && this.showExistingActionStep) {
        return 3
      }
      return 5
    },

    displayStepCurrent() {
      if (this.userFlowType === 'existing' && this.selectedAction === 'persona') {
        return this.currentStep === 5 ? 3 : Math.min(this.currentStep, 2)
      }
      if (this.userFlowType === 'existing' && this.selectedAction === 'voice') {
        if (this.currentStep === 3) return 2
        if (this.currentStep === 5) return 3
      }
      if (this.userFlowType === 'existing' && this.selectedAction === 'bind') {
        if (this.currentStep === 4) return 3
        if (this.currentStep === 5) return 4
      }
      if (this.userFlowType === 'existing' && this.showExistingActionStep) {
        return 2
      }
      return Math.min(this.currentStep, this.displayStepTotal)
    },

    progressPercent() {
      return (this.displayStepCurrent / this.displayStepTotal) * 100
    },

    existingActionLabel() {
      const map = {
        persona: '已更新娃娃人设',
        voice: '已更新娃娃声音',
        bind: '已完成设备连接'
      }
      return map[this.selectedAction] || '已完成本次调整'
    },

    completionKicker() {
      return this.isExistingQuickEditFlow ? '调整完成 · 已保存' : '第 5 步 · 开始陪伴'
    },

    completionTitle() {
      return this.isExistingQuickEditFlow ? '你的修改已经保存好了' : '你的 AI 娃娃已准备好陪伴你'
    },

    completionDesc() {
      return this.isExistingQuickEditFlow
        ? '这次调整已经生效，你可以继续去控制台完善其他设置'
        : '从今天开始，TA 会在每次对话中慢慢成长'
    },

    completionButtonText() {
      return this.isExistingQuickEditFlow ? '返回控制台' : '开始陪伴对话'
    },

    existingFlowSummary() {
      if (!this.agentId) {
        return '你可以直接修改现有人设、声音，或补充绑定新设备'
      }
      const selected = this.existingAgents.find((agent) => String(agent.id || agent.agentId || '') === String(this.agentId))
      const deviceCount = selected && selected.deviceCount ? selected.deviceCount : 0
      // 尝试从 voiceList 中匹配友好名称
      let voiceLabel = ''
      if (this.currentAgentConfig && this.currentAgentConfig.ttsVoiceId) {
        const rawId = String(this.currentAgentConfig.ttsVoiceId)
        const matched = this.voiceList.find((v) => String(this.getVoiceId(v)) === rawId)
        voiceLabel = matched ? this.getVoiceDisplayName(matched) : rawId
      }
      const parts = []
      if (deviceCount > 0) {
        parts.push(`已绑定 ${deviceCount} 台设备`)
      } else {
        parts.push('暂未绑定设备')
      }
      if (voiceLabel) {
        parts.push(`声音：${voiceLabel}`)
      }
      return parts.join(' · ')
    },

    displayUsername() {
      if (this.userInfo && this.userInfo.username) {
        return this.userInfo.username
      }
      const storeUser = this.$store && this.$store.getters ? this.$store.getters.getUserInfo : null
      if (storeUser && storeUser.username) {
        return storeUser.username
      }
      return '未登录'
    }
  },

  data() {
    return {
      currentStep: 1,
      loading: false,
      userInfo: {
        username: ''
      },

      // Step 1
      selectMode: null, // 'new' | 'existing' | null
      agentName: '小智',
      agentId: null,
      existingAgents: [],
      selectedExistingAgent: null,
      userFlowType: 'new',
      selectedAction: 'all',
      showExistingActionStep: false,
      currentAgentConfig: {},

      // Step 2
      codeArr: ['', '', '', '', '', ''],
      bindError: '',
      deviceBound: false,

      // Step 3 - persona
      persona: {
        nickname: '',
        gender: '',
        age: '',
        zodiac: '',
        mbti: '',
        job: '',
        hobbies: [],
        style: '',
        note: ''
      },
      personaAdvancedOpen: [],

      genderOpts: ['男', '女', '不想说'],
      ageOpts: ['18岁以下', '18~25', '26~35', '36~45', '45+'],
      zodiacOpts: ['白羊座', '金牛座', '双子座', '巨蟹座', '狮子座', '处女座', '天秤座', '天蝎座', '射手座', '摩羯座', '水瓶座', '双鱼座'],
      mbtiOpts: [
        'INTJ', 'INTP', 'ENTJ', 'ENTP',
        'INFJ', 'INFP', 'ENFJ', 'ENFP',
        'ISTJ', 'ISFJ', 'ESTJ', 'ESFJ',
        'ISTP', 'ISFP', 'ESTP', 'ESFP',
        '不知道'
      ],
      hobbyOpts: ['健身', '游戏', '音乐', '美食', '旅行', '读书', '追剧', '宠物', '摄影', '运动', '编程', '手工'],
      styleOpts: ['简洁直接', '温柔耐心', '幽默活泼', '专业严谨'],

      // Step 4 - voice
      ttsPlatformList: [],
      selectedTtsModelId: '',
      voiceList: [],
      voiceLoading: false,
      selectedVoice: null
    }
  },

  mounted() {
    this.fetchUserInfo()
    this.loadTtsPlatforms()
  },

  methods: {
    fetchUserInfo() {
      userApi.getUserInfo(({ data }) => {
        if (data && data.code === 0 && data.data) {
          this.userInfo = data.data
        }
      }, () => {
        const storeUser = this.$store && this.$store.getters ? this.$store.getters.getUserInfo : null
        if (storeUser && storeUser.username) {
          this.userInfo = storeUser
        }
      })
    },

    // ── Step 1 ──
    // 创建新 Agent
    handleStep1Create() {
      if (!this.agentName.trim()) {
        this.agentName = '小智'
      }
      this.userFlowType = 'new'
      this.selectedAction = 'all'
      this.showExistingActionStep = false
      this.currentAgentConfig = {}
      this.deviceBound = false
      this.loading = true
      Api.agent.addAgent(this.agentName.trim(), ({ data }) => {
        this.loading = false
        if (data.code === 0) {
          this.agentId = data.data
          this.currentStep = 2
        } else {
          this.$message.error(data.msg || '创建智能体失败')
        }
      })
    },

    // 加载现有 Agent 列表
    loadExistingAgents() {
      this.loading = true
      Api.agent.getAgentList(({ data }) => {
        this.loading = false
        if (data.code === 0) {
          this.existingAgents = (data.data || []).map((agent) => ({
            ...agent,
            id: String(agent.id || agent.agentId || ''),
            agentName: agent.agentName || agent.name || '未命名伙伴',
            deviceCount: 0
          }))
          if (this.existingAgents.length === 0) {
            this.$message.warning('暂无现有伙伴，请创建新伙伴')
            this.selectMode = null
          } else {
            this.selectMode = 'existing'
            this.userFlowType = 'existing'
            if (!this.selectedExistingAgent) {
              this.selectedExistingAgent = String(this.existingAgents[0].id || this.existingAgents[0].agentId || '')
            }
            this.loadExistingAgentStatuses()
          }
        } else {
          this.$message.error(data.msg || '加载伙伴列表失败')
        }
      })
    },

    selectExistingAgent(agent) {
      this.selectedExistingAgent = String(agent.id || agent.agentId || '')
      this.bindError = ''
    },

    loadExistingAgentStatuses() {
      this.existingAgents.forEach((agent, index) => {
        const agentId = String(agent.id || agent.agentId || '')
        if (!agentId) return
        Api.device.getAgentBindDevices(agentId, (res) => {
          const deviceCount = this.extractDeviceCount(res)
          this.$set(this.existingAgents, index, {
            ...this.existingAgents[index],
            deviceCount
          })
        })
      })
    },

    extractDeviceCount(res) {
      const list = this.extractDeviceList(res)
      return Array.isArray(list) ? list.length : 0
    },

    extractDeviceList(res) {
      if (Array.isArray(res)) {
        return res
      }
      const data = res && res.data ? res.data : res
      if (Array.isArray(data)) {
        return data
      }
      const candidates = [
        data && data.data,
        data && data.list,
        data && data.rows,
        data && data.records,
        data && data.data && data.data.list
      ]
      for (const candidate of candidates) {
        if (Array.isArray(candidate)) {
          return candidate
        }
      }
      return []
    },

    prepareSelectedAgentContext(agentId, callback) {
      Api.agent.getDeviceConfig(agentId, ({ data }) => {
        const cfg = data && data.code === 0 ? (data.data || {}) : {}
        this.currentAgentConfig = cfg
        const selected = this.existingAgents.find((agent) => String(agent.id || agent.agentId || '') === String(agentId))
        const boundCount = selected && selected.deviceCount ? selected.deviceCount : 0
        this.deviceBound = boundCount > 0
        if (cfg.ttsModelId) {
          this.selectedTtsModelId = cfg.ttsModelId
          this.loadVoiceList()
        }
        if (callback) callback(boundCount)
      })
    },

    syncSelectedVoiceWithConfig() {
      if (!this.currentAgentConfig || !this.currentAgentConfig.ttsVoiceId) {
        return
      }
      const targetId = String(this.currentAgentConfig.ttsVoiceId)
      const matched = this.voiceList.find((voice) => String(this.getVoiceId(voice)) === targetId)
      if (matched) {
        this.selectedVoice = matched
      }
    },

    // 选择现有 Agent
    handleStep1Existing() {
      const agentId = String(this.selectedExistingAgent || '').trim()
      if (!agentId) {
        this.$message.warning('请选择一个伙伴')
        return
      }
      const selected = this.existingAgents.find((agent) => {
        const id = String(agent.id || agent.agentId || '')
        return id === agentId
      })
      this.agentId = agentId
      if (selected && (selected.agentName || selected.name)) {
        this.agentName = selected.agentName || selected.name
      }
      this.userFlowType = 'existing'
      this.selectedAction = 'all'
      this.prepareSelectedAgentContext(agentId, (boundCount) => {
        this.showExistingActionStep = boundCount > 0
        this.currentStep = 2
      })
    },

    startExistingAction(action) {
      this.selectedAction = action
      this.showExistingActionStep = false
      if (action === 'persona') {
        this.currentStep = 2
      } else if (action === 'voice') {
        this.currentStep = 3
      } else if (action === 'bind') {
        this.currentStep = 4
      }
    },

    isAgentSelected(agent) {
      const current = String(this.selectedExistingAgent || '')
      const target = String(agent.id || agent.agentId || '')
      return current === target
    },

    hasPersonaProfile() {
      const p = this.persona
      return !!(p.nickname || p.gender || p.age || p.zodiac || p.mbti ||
        p.job || p.hobbies.length || p.style || p.note)
    },

    getSetupProgressText() {
      const completedCount = 1 +
        (this.hasPersonaProfile() ? 1 : 0) +
        (this.selectedVoice ? 1 : 0) +
        (this.deviceBound ? 1 : 0)
      return `${completedCount}/4`
    },

    // ── Step 2 ──
    onCodeInput(i) {
      // 自动跳到下一格
      const val = this.codeArr[i - 1]
      if (val && val.length >= 1) {
        this.codeArr[i - 1] = val[0]
        if (i < 6) {
          this.$nextTick(() => {
            const next = this.$refs['code' + (i + 1)]
            if (next && next[0]) next[0].focus()
          })
        }
      }
      this.bindError = ''
      this.$forceUpdate()
    },

    onCodeDelete(i) {
      if (!this.codeArr[i - 1] && i > 1) {
        this.$nextTick(() => {
          const prev = this.$refs['code' + (i - 1)]
          if (prev && prev[0]) prev[0].focus()
        })
      }
    },

    onCodePaste(e) {
      const text = (e.clipboardData || window.clipboardData).getData('text').replace(/\D/g, '').slice(0, 6)
      if (text.length > 0) {
        for (let i = 0; i < 6; i++) {
          this.$set(this.codeArr, i, text[i] || '')
        }
        this.$nextTick(() => {
          const last = this.$refs['code6']
          if (last && last[0]) last[0].focus()
        })
      }
    },

    handleStep2() {
      if (!this.agentId) {
        this.$message.warning('请先选择或创建伙伴')
        this.currentStep = 1
        return
      }
      if (!this.hasPersonaProfile()) {
        this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'persona' ? 5 : 3
        return
      }

      const p = this.persona

      const startMarker = '【用户信息-引导配置开始】'
      const endMarker = '【用户信息-引导配置结束】'

      // 组合 system prompt 追加段落
      let personaText = `${startMarker}\n`
      if (p.nickname) personaText += `我的昵称是${p.nickname}。\n`
      if (p.gender) personaText += `性别：${p.gender}。\n`
      if (p.age) personaText += `年龄段：${p.age}。\n`
      if (p.zodiac) personaText += `星座：${p.zodiac}。\n`
      if (p.mbti && p.mbti !== '不知道') personaText += `MBTI：${p.mbti}。\n`
      if (p.job) personaText += `职业：${p.job}。\n`
      if (p.hobbies.length) personaText += `兴趣爱好：${p.hobbies.join('、')}。\n`
      if (p.style) personaText += `偏好的说话风格：${p.style}。\n`
      if (p.note) personaText += `其他说明：${p.note}。\n`
      personaText += endMarker

      this.loading = true
      // 先获取当前 agent 配置，再追加 persona
      Api.agent.getDeviceConfig(this.agentId, ({ data }) => {
        if (data.code === 0) {
          const cfg = data.data || {}
          const existingPrompt = cfg.systemPrompt || ''
          const cleanedPrompt = existingPrompt
            .replace(new RegExp(`${startMarker}[\\s\\S]*?${endMarker}\\n?`, 'g'), '')
            .trim()
          const newPrompt = cleanedPrompt
            ? cleanedPrompt + '\n\n' + personaText
            : personaText

          Api.agent.updateAgentConfig(this.agentId, {
            ...cfg,
            systemPrompt: newPrompt
          }, () => {
            this.loading = false
            this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'persona' ? 5 : 3
          })
        } else {
          this.loading = false
          this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'persona' ? 5 : 3
        }
      })
    },

    // ── Step 3 ──
    toggleHobby(h) {
      const idx = this.persona.hobbies.indexOf(h)
      if (idx === -1) {
        this.persona.hobbies.push(h)
      } else {
        this.persona.hobbies.splice(idx, 1)
      }
    },

    handleStep3() {
      if (!this.agentId || !this.selectedVoice) {
        this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'voice' ? 5 : 4
        return
      }
      this.loading = true
      Api.agent.getDeviceConfig(this.agentId, ({ data }) => {
        if (data.code === 0) {
          const cfg = data.data || {}
          Api.agent.updateAgentConfig(this.agentId, {
            ...cfg,
            ttsModelId: this.selectedTtsModelId,
            ttsVoiceId: this.getVoiceId(this.selectedVoice)
          }, () => {
            this.loading = false
            this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'voice' ? 5 : 4
          })
        } else {
          this.loading = false
          this.currentStep = this.userFlowType === 'existing' && this.selectedAction === 'voice' ? 5 : 4
        }
      })
    },

    // ── Step 4 ──
    loadTtsPlatforms() {
      Api.voiceResource.getTtsPlatformList((res) => {
        if (res.data.code === 0) {
          this.ttsPlatformList = res.data.data || []
          // 优先选 EdgeTTS，其次第一个
          const edge = this.ttsPlatformList.find(p => p.id === 'TTS_EdgeTTS')
          const gptsovits = this.ttsPlatformList.find(p => p.id === 'TTS_GPT_SOVITS_V2')
          const preferred = edge || gptsovits || this.ttsPlatformList[0]
          if (preferred) {
            this.selectedTtsModelId = preferred.id
            this.loadVoiceList()
          }
        } else if (res.data.code === 403) {
          // 权限不足时静默处理，不弹窗，友好降级
          console.log('[Onboarding] 403静默处理已生效');
          this.ttsPlatformList = [];
          this.selectedTtsModelId = '';
          this.$message && this.$message.info ? this.$message.info('暂无可用语音平台，部分功能受限') : void 0;
        }
      })
    },

    loadVoiceList() {
      if (!this.selectedTtsModelId) return
      this.voiceLoading = true
      this.voiceList = []
      this.selectedVoice = null
      Api.model.getModelVoices(this.selectedTtsModelId, '', ({ data }) => {
        if (data && data.code === 0 && Array.isArray(data.data) && data.data.length > 0) {
          this.applyVoiceList(data.data)
          this.syncSelectedVoiceWithConfig()
          this.voiceLoading = false
          return
        }

        Api.timbre.getVoiceList({ ttsModelId: this.selectedTtsModelId, page: 1, limit: 50 }, (res) => {
          const list = this.extractVoiceArray(res)
          this.applyVoiceList(list)
          this.syncSelectedVoiceWithConfig()
          this.voiceLoading = false
        })
      })
    },

    applyVoiceList(list) {
      this.voiceList = (list || []).map((item, index) => this.normalizeVoiceItem(item, index))
    },

    extractVoiceArray(res) {
      if (Array.isArray(res)) {
        return res
      }

      if (!res || typeof res !== 'object') {
        return []
      }

      const candidates = [
        res.list,
        res.data,
        res.data && res.data.list,
        res.data && res.data.data,
        res.data && res.data.data && res.data.data.list,
        res.rows,
        res.records
      ]

      for (const candidate of candidates) {
        if (Array.isArray(candidate)) {
          return candidate
        }
      }

      return []
    },

    normalizeVoiceItem(item, index) {
      if (!item || typeof item !== 'object') {
        return {
          id: `voice-${index}`,
          name: ''
        }
      }

      const resolvedId = item.id || item.voiceId || item.ttsVoice || item.voiceCode || item.code || `voice-${index}`
      const resolvedName = item.name || item.voiceName || item.title || item.ttsVoice || item.voiceId || ''

      return {
        ...item,
        id: resolvedId,
        name: resolvedName
      }
    },

    getVoiceId(voice) {
      if (!voice) {
        return ''
      }
      return voice.id || voice.voiceId || voice.ttsVoice || voice.voiceCode || voice.code || ''
    },

    getVoiceDisplayName(voice) {
      if (!voice) {
        return ''
      }
      const realName = voice.name || voice.voiceName || voice.title || voice.ttsVoice || ''
      if (realName) {
        return realName
      }
      const voiceId = this.getVoiceId(voice)
      return voiceId ? `未命名音色（${voiceId}）` : '未命名音色'
    },

    handleStep4() {
      if (!this.agentId) {
        this.$message.warning('请先选择或创建伙伴')
        this.currentStep = 1
        return
      }
      const code = this.codeArr.join('')
      if (code.length < 6) {
        this.bindError = '请输入完整的 6 位验证码'
        return
      }
      this.loading = true
      this.bindError = ''
      Api.device.bindDevice(this.agentId, code, ({ data }) => {
        this.loading = false
        if (data.code === 0) {
          this.deviceBound = true
          this.currentStep = 5
        } else {
          this.bindError = data.msg || '验证码不正确，请重试'
        }
      })
    },

    // ── 跳过 ──
    skipStep() {
      if (this.currentStep === 2) {
        if (this.showExistingActionStep) {
          this.goHome()
          return
        }
        if (this.userFlowType === 'existing' && this.selectedAction === 'persona') {
          this.currentStep = 5
          return
        }
        this.currentStep = 3
        return
      }
      if (this.currentStep === 3) {
        if (this.userFlowType === 'existing' && this.selectedAction === 'voice') {
          this.currentStep = 5
          return
        }
        this.currentStep = 4
        return
      }
      if (this.currentStep === 4) {
        this.bindError = ''
        this.codeArr = ['', '', '', '', '', '']
        this.currentStep = 5
        return
      }
      this.currentStep = Math.min(this.currentStep + 1, 5)
    },

    // ── 完成 ──
    goHome() {
      localStorage.removeItem('needsOnboarding')
      this.$router.push('/home')
    }
  }
}
</script>

<style lang="scss" scoped>
.onboarding-wrap {
  min-height: 100vh;
  background:
    radial-gradient(1200px 600px at 10% -10%, rgba(246, 183, 193, 0.18), transparent 55%),
    radial-gradient(1000px 500px at 110% 0%, rgba(139, 124, 246, 0.14), transparent 50%),
    linear-gradient(180deg, #fff8f6 0%, #f8f1ff 45%, #fff4f2 100%);
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 24px 16px 44px;
}

.onboarding-header {
  width: 100%;
  max-width: 980px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;

  .header-right {
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .header-logo {
    display: flex;
    align-items: center;
    gap: 10px;

    img {
      width: 36px;
      height: 36px;
    }

    .brand {
      font-size: 20px;
      font-weight: 800;
      color: #253046;
      letter-spacing: 0.5px;
    }
  }

  .step-badge {
    font-size: 13px;
    color: #52607a;
    background: rgba(255, 255, 255, 0.92);
    border: 1px solid #dbe3ff;
    padding: 6px 12px;
    border-radius: 20px;
    box-shadow: 0 6px 20px rgba(87, 120, 255, 0.08);
    font-weight: 600;
  }

  .account-pill {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 6px 10px;
    border-radius: 999px;
    border: 1px solid #dbe3ff;
    background: rgba(255, 255, 255, 0.92);
    box-shadow: 0 6px 20px rgba(87, 120, 255, 0.08);

    .account-avatar {
      width: 24px;
      height: 24px;
      border-radius: 50%;
      flex-shrink: 0;
    }

    .account-meta {
      display: flex;
      flex-direction: column;
      line-height: 1.1;
    }

    .account-label {
      font-size: 11px;
      color: #8b95ad;
    }

    .account-name {
      font-size: 13px;
      color: #2f3a53;
      font-weight: 700;
      max-width: 120px;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
  }
}

.progress-track {
  width: 100%;
  max-width: 980px;
  height: 10px;
  background: rgba(242, 231, 255, 0.96);
  margin: 4px 0 18px;
  border-radius: 999px;
  overflow: hidden;
  box-shadow: inset 0 1px 2px rgba(17, 24, 39, 0.06);

  .progress-fill {
    height: 100%;
    background: linear-gradient(90deg, #8b7cf6, #f6b7c1 55%, #d99de5);
    transition: width 0.4s ease;
    box-shadow: 0 8px 18px rgba(139, 124, 246, 0.26);
  }
}

.onboarding-body {
  width: 100%;
  max-width: 980px;
  padding: 0 0 20px;
  flex: 1;
}

.step-panel {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 42px 40px;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.98) 0%, rgba(255, 249, 251, 0.95) 100%);
  border: 1px solid rgba(234, 223, 244, 0.94);
  border-radius: 32px;
  box-shadow:
    0 24px 54px rgba(139, 124, 246, 0.12),
    0 6px 18px rgba(246, 183, 193, 0.08);
  backdrop-filter: blur(12px);
  animation: fadeIn 0.3s ease;
  max-width: 780px;
  margin: 0 auto;

  .step-icon {
    font-size: 62px;
    margin-bottom: 18px;
    filter: drop-shadow(0 10px 18px rgba(139, 124, 246, 0.14));
  }

  .done-bounce {
    animation: bounce 0.6s ease;
  }

  .step-title {
    font-size: 34px;
    font-weight: 800;
    color: #1f2a44;
    margin: 0 0 8px;
    text-align: center;
    letter-spacing: 0.2px;
  }

  .step-kicker {
    font-size: 12px;
    color: #7a6ae8;
    background: rgba(139, 124, 246, 0.10);
    border: 1px solid #eadff4;
    border-radius: 999px;
    padding: 4px 10px;
    margin: 0 0 12px;
    font-weight: 700;
    letter-spacing: 0.4px;
  }

  .step-desc {
    font-size: 16px;
    color: #697289;
    text-align: center;
    margin: 0 0 26px;
    line-height: 1.6;
  }

  .main-input {
    width: 100%;
    max-width: 540px;
    font-size: 18px;
    margin-bottom: 24px;

    ::v-deep .el-input__inner {
      font-size: 18px;
      height: 58px;
      line-height: 58px;
      border-radius: 18px;
      text-align: center;
      border: 1px solid #eadff4;
      box-shadow: 0 8px 18px rgba(139, 124, 246, 0.08);
    }
  }
}

.btn-next {
  width: 100%;
  max-width: 540px;
  height: 54px;
  font-size: 16px;
  border-radius: 999px;
  background: linear-gradient(135deg, #8b7cf6, #f6b7c1 65%, #d99de5);
  border: none;
  margin-top: 8px;
  font-weight: 700;
  box-shadow: 0 16px 30px rgba(139, 124, 246, 0.22);

  &:hover {
    opacity: 0.96;
    transform: translateY(-1px);
  }
}

.btn-skip {
  width: 100%;
  max-width: 540px;
  margin-top: 12px;
  height: 46px;
  font-size: 14px;
  border-radius: 999px;
  color: #8b7cf6;
  border-color: #eadff4;
  background: rgba(255, 255, 255, 0.92);
}

// 6位验证码输入
.code-inputs {
  display: flex;
  gap: 12px;
  justify-content: center;
  margin-bottom: 18px;

  .code-box {
    width: 56px;
    height: 62px;
    border: 2px solid #d8e1ff;
    border-radius: 14px;
    font-size: 24px;
    font-weight: 700;
    text-align: center;
    outline: none;
    color: #2e344b;
    background: #fff;
    transition: all 0.2s;

    &:focus {
      border-color: #8b7cf6;
      box-shadow: 0 0 0 4px rgba(139, 124, 246, 0.15);
    }
  }
}

.error-text {
  color: #f56c6c;
  font-size: 13px;
  margin: -8px 0 12px;
  align-self: flex-start;
  max-width: 540px;
}

.hint-collapse {
  width: 100%;
  max-width: 540px;
  margin-top: 16px;
  border: none;
  border-radius: 12px;
  background: #f7f9ff;
  padding: 0 14px;

  ::v-deep .el-collapse-item__header {
    font-size: 13px;
    color: #4e6df6;
    border: none;
    background: transparent;
    font-weight: 600;
  }

  ::v-deep .el-collapse-item__wrap {
    border: none;
    background: transparent;
  }

  p {
    font-size: 13px;
    color: #666;
    margin: 4px 0;
  }
}

// 个性设置表单
.persona-form {
  width: 100%;
  max-width: 620px;

  .form-row {
    margin-bottom: 16px;
    width: 100%;

    label {
      display: block;
      font-size: 13px;
      color: #525c73;
      margin-bottom: 6px;
      font-weight: 600;
    }

    .form-help {
      margin: 8px 0 0;
      font-size: 12px;
      color: #8a95ad;
      line-height: 1.4;
    }
  }
}

.persona-collapse {
  width: 100%;
  margin-top: 6px;
  border: 1px solid #e6ecff;
  border-radius: 14px;
  background: #f9fbff;
  padding: 0 12px;

  ::v-deep .el-collapse-item__header {
    height: 44px;
    line-height: 44px;
    border: none;
    background: transparent;
    color: #4d5a80;
    font-size: 13px;
    font-weight: 700;
  }

  ::v-deep .el-collapse-item__wrap {
    border: none;
    background: transparent;
  }

  ::v-deep .el-collapse-item__content {
    padding-bottom: 8px;
  }
}

.chip-group {
  display: flex;
  gap: 8px;

  &.flex-wrap { flex-wrap: wrap; }

  .chip {
    padding: 6px 14px;
    border-radius: 20px;
    border: 1.5px solid #d6defa;
    font-size: 13px;
    cursor: pointer;
    background: #fff;
    color: #4e576d;
    transition: all 0.15s;
    user-select: none;

    &.active {
      background: linear-gradient(135deg, #8b7cf6, #c47fd4);
      border-color: #8b7cf6;
      color: #fff;
      box-shadow: 0 6px 16px rgba(139, 124, 246, 0.28);
    }

    &:hover:not(.active) { border-color: #8b7cf6; color: #8b7cf6; }
  }
}

// 音色列表
.loading-area {
  padding: 40px 0;
  color: #8a93ab;
  font-size: 14px;
  display: flex;
  align-items: center;
  gap: 8px;
}

.empty-tip {
  color: #8a93ab;
  font-size: 14px;
  padding: 30px 0;
}

.voice-list {
  width: 100%;
  max-width: 620px;
  max-height: 320px;
  overflow-y: auto;
  margin-bottom: 16px;
  display: flex;
  flex-direction: column;
  gap: 8px;

  .voice-card {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 13px 16px;
    border-radius: 14px;
    border: 2px solid #e1e7fb;
    background: #fff;
    cursor: pointer;
    transition: all 0.15s;

    .voice-name {
      font-size: 14px;
      color: #2f3750;
      font-weight: 600;
    }

    &:hover {
      border-color: #8b7cf6;
      box-shadow: 0 8px 18px rgba(139, 124, 246, 0.14);
    }

    &.selected {
      border-color: #8b7cf6;
      background: #f5f2ff;
    }
  }
}

.voice-config-header {
  width: 100%;
  max-width: 620px;
  margin-bottom: 10px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;

  .voice-config-title {
    font-size: 14px;
    font-weight: 700;
    color: #3a4762;
  }

  .voice-config-hint {
    font-size: 12px;
    color: #8b95ad;
  }
}

.voice-form-row {
  width: 100%;
  max-width: 620px;
}

// 完成页 - 摘要卡片
.done-panel { padding-top: 32px; }

.summary-card {
  width: 100%;
  max-width: 620px;
  background: #fff;
  border-radius: 22px;
  border: 1px solid #eadff4;
  padding: 20px;
  margin: 20px 0 28px;
  box-shadow: 0 16px 32px rgba(139, 124, 246, 0.10);

  .summary-row {
    display: flex;
    justify-content: space-between;
    padding: 10px 0;
    border-bottom: 1px solid #f5f5f5;

    &:last-child { border-bottom: none; }

    .s-label { font-size: 14px; color: #888; }
    .s-value { font-size: 14px; color: #333; font-weight: 500; }
  }
}

.growth-tip {
  width: 100%;
  max-width: 620px;
  border: 1px solid #dfe7ff;
  background: linear-gradient(180deg, #f7f9ff 0%, #f0f4ff 100%);
  color: #3d4a68;
  font-size: 13px;
  font-weight: 600;
  border-radius: 14px;
  padding: 12px 14px;
  margin: 4px 0 10px;
}

.existing-summary-card {
  width: 100%;
  max-width: 620px;
  border: 1px solid #eadff4;
  background: linear-gradient(180deg, #fffafd 0%, #f8f1ff 100%);
  border-radius: 22px;
  padding: 16px 18px;
  margin: 4px 0 18px;
  display: flex;
  align-items: center;
  gap: 14px;

  .summary-emoji {
    font-size: 36px;
    line-height: 1;
    flex-shrink: 0;
  }

  .summary-text {
    flex: 1;
    min-width: 0;
  }

  .summary-main {
    font-size: 18px;
    font-weight: 700;
    color: #2a3656;
    margin-bottom: 4px;
  }

  .summary-sub {
    font-size: 13px;
    color: #73809d;
    line-height: 1.6;
  }
}

.action-grid {
  width: 100%;
  max-width: 620px;
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 12px;
}

.action-card {
  padding: 22px 18px;
  border-radius: 22px;
  border: 2px solid #eadff4;
  background: #fff;
  cursor: pointer;
  transition: all 0.2s;
  text-align: center;

  &:hover {
    border-color: #8b7cf6;
    box-shadow: 0 16px 30px rgba(139, 124, 246, 0.14);
    transform: translateY(-2px);
  }

  .action-icon {
    font-size: 30px;
    margin-bottom: 10px;
  }

  .action-title {
    font-size: 15px;
    font-weight: 700;
    color: #2f3d5d;
    margin-bottom: 6px;
  }

  .action-desc {
    font-size: 12px;
    color: #8590a8;
    line-height: 1.5;
  }
}



// 模式选择器
  .mode-selector {
    animation: fadeIn 0.3s ease;
    width: 100%;
    max-width: 700px;
    margin: 0 auto;

    .mode-grid {
      width: 100%;
      display: grid;
      grid-template-columns: repeat(2, minmax(0, 1fr));
      gap: 28px;
      margin-top: 32px;
      position: relative;
    }

    .mode-card {
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 38px 22px 32px 22px;
      border: 2.5px solid #eadff4;
      border-radius: 28px;
      background: linear-gradient(135deg, #fff 80%, #f8f1ff 100%);
      box-shadow: 0 10px 32px rgba(139, 124, 246, 0.10);
      cursor: pointer;
      transition: all 0.22s cubic-bezier(.4,1.2,.4,1);
      user-select: none;
      position: relative;
      overflow: visible;

      &:hover {
        border-image: linear-gradient(90deg, #8b7cf6 0%, #f6b7c1 100%) 1;
        box-shadow: 0 18px 36px rgba(139, 124, 246, 0.18);
        transform: translateY(-4px) scale(1.025);
        z-index: 2;
      }

      &:active {
        transform: translateY(0) scale(1.01);
      }

      .mode-icon {
        font-size: 54px;
        margin-bottom: 18px;
        background: linear-gradient(135deg, #8b7cf6 30%, #f6b7c1 100%);
        -webkit-background-clip: text;
        -webkit-text-fill-color: transparent;
        animation: modeIconFloat 2.2s infinite ease-in-out;
      }

      .mode-title {
        font-size: 18px;
        font-weight: 800;
        margin-bottom: 8px;
        color: #7a6ae8;
        letter-spacing: 0.02em;
        text-shadow: 0 2px 8px rgba(139, 124, 246, 0.08);
      }

      .mode-subtitle {
        font-size: 14px;
        color: #8a95ad;
        margin-bottom: 0;
        letter-spacing: 0.01em;
      }

      /* 角落装饰星星 */
      &::after {
        content: '✦';
        position: absolute;
        right: 18px;
        top: 18px;
        font-size: 18px;
        color: #f6b7c1;
        opacity: 0.22;
        pointer-events: none;
        filter: blur(0.5px);
      }
      &::before {
        content: '✧';
        position: absolute;
        left: 16px;
        bottom: 16px;
        font-size: 16px;
        color: #8b7cf6;
        opacity: 0.18;
        pointer-events: none;
        filter: blur(0.5px);
      }
    }
  }

@keyframes modeIconFloat {
  0% { transform: translateY(0); }
  50% { transform: translateY(-7px) scale(1.08); }
  100% { transform: translateY(0); }
}

.mode-detail-panel {
  width: 100%;
  animation: slideInUp 0.3s ease;
}

// Agent 列表
.empty-state {
  text-align: center;
  padding: 40px 0;
  color: #8a93ab;
  font-size: 14px;
}

.agent-list {
  width: 100%;
  max-width: 640px;
  max-height: 400px;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin: 20px 0;

  .agent-item {
    display: flex;
    align-items: center;
    padding: 14px 16px;
    border-radius: 14px;
    border: 2px solid #e1e7fb;
    background: #fff;
    cursor: pointer;
    transition: all 0.15s;

    &:hover {
      border-color: #8b7cf6;
      background: #f9f7ff;
    }

    &.active {
      border-color: #8b7cf6;
      background: #f3f0ff;
    }

    .agent-avatar {
      font-size: 28px;
      margin-right: 14px;
      flex-shrink: 0;
    }

    .agent-meta {
      flex: 1;
      min-width: 0;
      display: flex;
      flex-direction: column;
      gap: 4px;
    }

    .agent-name {
      font-size: 18px;
      font-weight: 700;
      color: #273553;
      line-height: 1.2;
    }

    .agent-id {
      font-size: 13px;
      color: #8a95ad;
      line-height: 1.2;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
      max-width: 100%;
    }

    .agent-status-row {
      margin-top: 2px;
    }

    .agent-status {
      display: inline-flex;
      align-items: center;
      padding: 3px 10px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 700;

      &.bound {
        color: #2b6b45;
        background: #ecfbf2;
        border: 1px solid #ccefdc;
      }

      &.unbound {
        color: #8b5e16;
        background: #fff7e7;
        border: 1px solid #f8e0a6;
      }
    }

    .agent-check {
      width: 20px;
      height: 20px;
      border-radius: 50%;
      border: 2px solid #c7d3fb;
      margin-left: 12px;
      flex-shrink: 0;
      position: relative;
      transition: all 0.2s;

      &.active {
        border-color: #8b7cf6;
        background: linear-gradient(135deg, #8b7cf6, #c47fd4);
      }

      &.active::after {
        content: '';
        width: 8px;
        height: 8px;
        border-radius: 50%;
        background: #fff;
        position: absolute;
        top: 50%;
        left: 50%;
        transform: translate(-50%, -50%);
      }
    }
  }
}

// 布局辅助类
.flex-1 {
  flex: 1;
}

::v-deep .el-input__inner,
::v-deep .el-select .el-input__inner,
::v-deep .el-textarea__inner {
  border-radius: 12px;
  border-color: #d7e0fb;
}

::v-deep .el-input__inner:focus,
::v-deep .el-textarea__inner:focus {
  border-color: #8b7cf6;
}

@keyframes fadeIn {
  from {
    opacity: 0;
    transform: translateY(8px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

@keyframes bounce {
  0%, 100% {
    transform: scale(1);
  }
  35% {
    transform: scale(1.1);
  }
  65% {
    transform: scale(0.96);
  }
}

@keyframes slideInUp {
  from {
    opacity: 0;
    transform: translateY(12px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

@media (max-width: 900px) {
  .onboarding-wrap {
    padding: 10px 10px 24px;
  }

  .onboarding-header,
  .progress-track,
  .onboarding-body {
    max-width: 100%;
  }

  .step-panel {
    padding: 24px 16px;
    border-radius: 18px;

    .step-title {
      font-size: 24px;
    }
  }

  .mode-selector .mode-grid {
    grid-template-columns: 1fr !important;
  }

  .action-grid {
    grid-template-columns: 1fr;
  }

  .onboarding-header .header-right {
    gap: 8px;
  }

  .onboarding-header .account-pill {
    padding: 4px 8px;
  }

  .onboarding-header .account-pill .account-name {
    max-width: 90px;
  }

  .code-inputs {
    gap: 8px;

    .code-box {
      width: 46px;
      height: 52px;
      font-size: 22px;
    }
  }
}

</style>


