<template>
  <div class="onboarding-wrap">
    <!-- 顶部 Logo + 步骤进度 -->
    <div class="onboarding-header">
      <div class="header-logo">
        <img src="@/assets/xiaozhi-logo.png" alt="logo" />
        <span class="brand">小智</span>
      </div>
      <span class="step-badge">{{ currentStep }} / 5</span>
    </div>

    <!-- 进度条 -->
    <div class="progress-track">
      <div class="progress-fill" :style="{ width: (currentStep / 5 * 100) + '%' }"></div>
    </div>

    <!-- 步骤内容区 -->
    <div class="onboarding-body">

      <!-- ── Step 1: 选择创建新Agent或选择现有Agent ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 1" key="s1" class="step-panel">
          <div class="step-icon">🤖</div>
          
          <!-- 模式选择 -->
          <div v-if="!selectMode" class="mode-selector">
            <h2 class="step-title">选择开始方式</h2>
            <p class="step-desc">新手快速上手 / 为现有伙伴配置</p>
            
            <div style="display: flex; gap: 20px; margin-top: 40px;">
              <div class="mode-card" @click="selectMode = 'new'">
                <div style="font-size: 48px; margin-bottom: 15px;">✨</div>
                <div style="font-size: 16px; font-weight: 600; margin-bottom: 5px;">创建新伙伴</div>
                <div style="font-size: 12px; color: #999;">快速创建一个新的 AI 伙伴</div>
              </div>
              
              <div class="mode-card" @click="loadExistingAgents">
                <div style="font-size: 48px; margin-bottom: 15px;">⚙️</div>
                <div style="font-size: 16px; font-weight: 600; margin-bottom: 5px;">选择现有伙伴</div>
                <div style="font-size: 12px; color: #999;">配置你已有的 AI 伙伴</div>
              </div>
            </div>
          </div>

          <!-- 创建新 Agent -->
          <div v-else-if="selectMode === 'new'" style="animation: slideInUp 0.3s ease;">
            <h2 class="step-title">给 TA 取个名字</h2>
            <p class="step-desc">这是你的专属 AI 伙伴，名字可以随时改</p>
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
          <div v-else-if="selectMode === 'existing'" style="animation: slideInUp 0.3s ease;">
            <h2 class="step-title">选择要配置的伙伴</h2>
            <p class="step-desc">为现有伙伴配置设备和人设</p>
            <div v-if="existingAgents.length === 0" class="empty-state">
              <p style="color: #999;">暂无现有伙伴</p>
            </div>
            <div v-else class="agent-list">
              <div
                v-for="agent in existingAgents"
                :key="agent.id"
                class="agent-item"
                :class="{ active: selectedExistingAgent === agent.id }"
                @click="selectedExistingAgent = agent.id"
              >
                <div style="font-size: 28px; margin-right: 15px;">🤖</div>
                <div style="flex: 1;">
                  <div style="font-weight: 600;">{{ agent.agentName }}</div>
                  <div style="font-size: 12px; color: #999;">ID: {{ agent.id }}</div>
                </div>
                <el-radio :label="agent.id" :model-value="selectedExistingAgent"></el-radio>
              </div>
            </div>
            <div style="display: flex; gap: 10px; margin-top: 20px;">
              <el-button type="primary" class="btn-next flex-1" :loading="loading" :disabled="!selectedExistingAgent" @click="handleStep1Existing">
                选择并继续
              </el-button>
              <el-button class="flex-1" @click="selectMode = null">返回选择</el-button>
            </div>
          </div>
        </div>
      </transition>

      <!-- ── Step 2: 绑定设备 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 2" key="s2" class="step-panel">
          <div class="step-icon">📡</div>
          <h2 class="step-title">输入设备验证码</h2>
          <p class="step-desc">开机后设备会播报 6 位数字<br />请在 3 分钟内输入</p>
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
          <el-button type="primary" class="btn-next" :loading="loading" @click="handleStep2">
            验证并绑定
          </el-button>
          <el-button class="btn-skip" @click="skipStep">稍后再绑</el-button>
          <el-collapse class="hint-collapse">
            <el-collapse-item title="没看到验证码？">
              <p>1. 确认设备已接通电源并连接 Wi-Fi</p>
              <p>2. 设备开机后会自动语音播报验证码</p>
              <p>3. 没有声音请重启设备后再试</p>
            </el-collapse-item>
          </el-collapse>
        </div>
      </transition>

      <!-- ── Step 3: 个性设置 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 3" key="s3" class="step-panel">
          <div class="step-icon">👤</div>
          <h2 class="step-title">告诉 TA 你是谁</h2>
          <p class="step-desc">全部选填，TA 会根据这些调整说话方式</p>

          <div class="persona-form">
            <div class="form-row">
              <label>昵称</label>
              <el-input v-model="persona.nickname" placeholder='比如"小雷"' />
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
          </div>

          <el-button type="primary" class="btn-next" :loading="loading" @click="handleStep3">
            下一步
          </el-button>
          <el-button class="btn-skip" @click="skipStep">跳过</el-button>
        </div>
      </transition>

      <!-- ── Step 4: 选音色 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 4" key="s4" class="step-panel">
          <div class="step-icon">🎙️</div>
          <h2 class="step-title">选一个声音</h2>
          <p class="step-desc">你也可以之后上传自己的声音做克隆</p>

          <!-- TTS 平台选择 -->
          <div class="form-row" style="margin-bottom:12px">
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
              :key="v.id"
              class="voice-card"
              :class="{ selected: selectedVoice && selectedVoice.id === v.id }"
              @click="selectedVoice = v"
            >
              <span class="voice-name">{{ v.name }}</span>
              <el-tag size="mini" v-if="selectedVoice && selectedVoice.id === v.id" type="success">已选</el-tag>
            </div>
          </div>

          <el-button
            type="primary"
            class="btn-next"
            :loading="loading"
            :disabled="!selectedVoice"
            @click="handleStep4"
          >
            使用选中音色
          </el-button>
          <el-button class="btn-skip" @click="skipStep">跳过（使用默认）</el-button>
        </div>
      </transition>

      <!-- ── Step 5: 完成 ── -->
      <transition name="fade" mode="out-in">
        <div v-if="currentStep === 5" key="s5" class="step-panel done-panel">
          <div class="step-icon done-bounce">🎉</div>
          <h2 class="step-title">已经可以开口了！</h2>
          <p class="step-desc">对着设备说 <strong>"你好{{ agentName }}"</strong> 试试</p>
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
              <span class="s-value">{{ selectedVoice ? selectedVoice.name : '默认' }}</span>
            </div>
          </div>
          <el-button type="primary" class="btn-next" @click="goHome">进入控制台</el-button>
        </div>
      </transition>

    </div><!-- /onboarding-body -->
  </div>
</template>

<script>
import Api from '@/apis/api'

export default {
  name: 'Onboarding',

  data() {
    return {
      currentStep: 1,
      loading: false,

      // Step 1
      selectMode: null, // 'new' | 'existing' | null
      agentName: '小智',
      agentId: null,
      existingAgents: [],
      selectedExistingAgent: null,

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
    this.loadTtsPlatforms()
  },

  methods: {
    // ── Step 1 ──
    // 创建新 Agent
    handleStep1Create() {
      if (!this.agentName.trim()) {
        this.agentName = '小智'
      }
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
          this.existingAgents = data.data || []
          if (this.existingAgents.length === 0) {
            this.$message.warning('暂无现有伙伴，请创建新伙伴')
            this.selectMode = null
          } else {
            this.selectMode = 'existing'
          }
        } else {
          this.$message.error(data.msg || '加载伙伴列表失败')
        }
      })
    },

    // 选择现有 Agent
    handleStep1Existing() {
      if (!this.selectedExistingAgent) {
        this.$message.warning('请选择一个伙伴')
        return
      }
      this.loading = true
      // 验证伙伴是否存在
      Api.agent.getDeviceConfig(this.selectedExistingAgent, ({ data }) => {
        this.loading = false
        if (data.code === 0) {
          this.agentId = this.selectedExistingAgent
          this.currentStep = 2
        } else {
          this.$message.error(data.msg || '加载伙伴配置失败')
        }
      })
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
          this.currentStep = 3
        } else {
          this.bindError = data.msg || '验证码不正确，请重试'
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
      const p = this.persona
      const hasAnything = p.nickname || p.gender || p.age || p.zodiac || p.mbti ||
        p.job || p.hobbies.length || p.style || p.note

      if (!hasAnything || !this.agentId) {
        this.currentStep = 4
        return
      }

      // 组合 system prompt 追加段落
      let personaText = '【用户信息】\n'
      if (p.nickname) personaText += `我的昵称是${p.nickname}。\n`
      if (p.gender) personaText += `性别：${p.gender}。\n`
      if (p.age) personaText += `年龄段：${p.age}。\n`
      if (p.zodiac) personaText += `星座：${p.zodiac}。\n`
      if (p.mbti && p.mbti !== '不知道') personaText += `MBTI：${p.mbti}。\n`
      if (p.job) personaText += `职业：${p.job}。\n`
      if (p.hobbies.length) personaText += `兴趣爱好：${p.hobbies.join('、')}。\n`
      if (p.style) personaText += `偏好的说话风格：${p.style}。\n`
      if (p.note) personaText += `其他说明：${p.note}。\n`

      this.loading = true
      // 先获取当前 agent 配置，再追加 persona
      Api.agent.getDeviceConfig(this.agentId, ({ data }) => {
        if (data.code === 0) {
          const cfg = data.data || {}
          const existingPrompt = cfg.systemPrompt || ''
          const newPrompt = existingPrompt
            ? existingPrompt + '\n\n' + personaText
            : personaText

          Api.agent.updateAgentConfig(this.agentId, {
            ...cfg,
            systemPrompt: newPrompt
          }, ({ data: r }) => {
            this.loading = false
            this.currentStep = 4
          })
        } else {
          this.loading = false
          this.currentStep = 4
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
        }
      })
    },

    loadVoiceList() {
      if (!this.selectedTtsModelId) return
      this.voiceLoading = true
      this.voiceList = []
      this.selectedVoice = null
      Api.timbre.getVoiceList({ ttsModelId: this.selectedTtsModelId, page: 1, limit: 50 }, (res) => {
        this.voiceLoading = false
        const list = res.data || res || []
        this.voiceList = Array.isArray(list) ? list : (list.list || [])
        if (this.voiceList.length > 0) {
          this.selectedVoice = this.voiceList[0]
        }
      })
    },

    handleStep4() {
      if (!this.selectedVoice || !this.agentId) {
        this.currentStep = 5
        return
      }
      this.loading = true
      Api.agent.getDeviceConfig(this.agentId, ({ data }) => {
        if (data.code === 0) {
          const cfg = data.data || {}
          Api.agent.updateAgentConfig(this.agentId, {
            ...cfg,
            ttsModelId: this.selectedTtsModelId,
            ttsVoiceId: this.selectedVoice.id
          }, () => {
            this.loading = false
            this.currentStep = 5
          })
        } else {
          this.loading = false
          this.currentStep = 5
        }
      })
    },

    // ── 跳过 ──
    skipStep() {
      this.currentStep++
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
  background: linear-gradient(135deg, #f0f4ff 0%, #fafbff 100%);
  display: flex;
  flex-direction: column;
  align-items: center;
}

.onboarding-header {
  width: 100%;
  max-width: 480px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 20px 24px 0;

  .header-logo {
    display: flex;
    align-items: center;
    gap: 8px;
    img { width: 36px; height: 36px; }
    .brand { font-size: 18px; font-weight: 700; color: #333; }
  }

  .step-badge {
    font-size: 13px;
    color: #888;
    background: #fff;
    border: 1px solid #e0e0e0;
    padding: 3px 10px;
    border-radius: 20px;
  }
}

.progress-track {
  width: 100%;
  max-width: 480px;
  height: 4px;
  background: #e6e9f5;
  margin: 12px 0;
  border-radius: 2px;

  .progress-fill {
    height: 100%;
    background: linear-gradient(90deg, #5778ff, #7b5ea7);
    border-radius: 2px;
    transition: width 0.4s ease;
  }
}

.onboarding-body {
  width: 100%;
  max-width: 480px;
  padding: 0 24px 60px;
  flex: 1;
}

.step-panel {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding-top: 20px;
  animation: fadeIn 0.3s ease;

  .step-icon {
    font-size: 52px;
    margin-bottom: 16px;
  }

  .done-bounce {
    animation: bounce 0.6s ease;
  }

  .step-title {
    font-size: 22px;
    font-weight: 700;
    color: #1a1a2e;
    margin: 0 0 8px;
    text-align: center;
  }

  .step-desc {
    font-size: 14px;
    color: #888;
    text-align: center;
    margin: 0 0 24px;
    line-height: 1.6;
  }

  .main-input {
    width: 100%;
    font-size: 18px;
    margin-bottom: 24px;

    ::v-deep .el-input__inner {
      font-size: 18px;
      height: 52px;
      line-height: 52px;
      border-radius: 12px;
      text-align: center;
    }
  }
}

.btn-next {
  width: 100%;
  height: 48px;
  font-size: 16px;
  border-radius: 12px;
  background: linear-gradient(135deg, #5778ff, #7b5ea7);
  border: none;
  margin-top: 8px;

  &:hover { opacity: 0.9; }
}

.btn-skip {
  width: 100%;
  margin-top: 12px;
  height: 40px;
  font-size: 14px;
  border-radius: 12px;
  color: #888;
  border-color: #ddd;
  background: transparent;
}

// 6位验证码输入
.code-inputs {
  display: flex;
  gap: 10px;
  justify-content: center;
  margin-bottom: 16px;

  .code-box {
    width: 48px;
    height: 56px;
    border: 2px solid #dde1f5;
    border-radius: 12px;
    font-size: 24px;
    font-weight: 700;
    text-align: center;
    outline: none;
    color: #333;
    background: #fff;
    transition: border-color 0.2s;

    &:focus { border-color: #5778ff; }
  }
}

.error-text {
  color: #f56c6c;
  font-size: 13px;
  margin: -8px 0 12px;
  align-self: flex-start;
}

.hint-collapse {
  width: 100%;
  margin-top: 16px;
  border: none;

  ::v-deep .el-collapse-item__header {
    font-size: 13px;
    color: #5778ff;
    border: none;
    background: transparent;
  }
  ::v-deep .el-collapse-item__wrap {
    border: none;
    background: transparent;
  }
  p { font-size: 13px; color: #666; margin: 4px 0; }
}

// 个性设置表单
.persona-form {
  width: 100%;

  .form-row {
    margin-bottom: 16px;
    width: 100%;

    label {
      display: block;
      font-size: 13px;
      color: #666;
      margin-bottom: 6px;
      font-weight: 500;
    }
  }
}

.chip-group {
  display: flex;
  gap: 8px;

  &.flex-wrap { flex-wrap: wrap; }

  .chip {
    padding: 5px 14px;
    border-radius: 20px;
    border: 1.5px solid #dde1f5;
    font-size: 13px;
    cursor: pointer;
    background: #fff;
    color: #555;
    transition: all 0.15s;
    user-select: none;

    &.active {
      background: #5778ff;
      border-color: #5778ff;
      color: #fff;
    }

    &:hover:not(.active) { border-color: #5778ff; color: #5778ff; }
  }
}

// 音色列表
.loading-area {
  padding: 40px 0;
  color: #aaa;
  font-size: 14px;
  display: flex;
  align-items: center;
  gap: 8px;
}

.empty-tip {
  color: #aaa;
  font-size: 14px;
  padding: 30px 0;
}

.voice-list {
  width: 100%;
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
    padding: 12px 16px;
    border-radius: 12px;
    border: 2px solid #edeef5;
    background: #fff;
    cursor: pointer;
    transition: all 0.15s;

    .voice-name { font-size: 14px; color: #333; }

    &:hover { border-color: #5778ff; }
    &.selected { border-color: #5778ff; background: #f0f4ff; }
  }
}

// 完成页 - 摘要卡片
.done-panel { padding-top: 32px; }

.summary-card {
  width: 100%;
  background: #fff;
  border-radius: 16px;
  padding: 20px;
  margin: 20px 0 28px;
  box-shadow: 0 2px 16px rgba(87, 120, 255, 0.08);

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



// 模式选择器
.mode-selector {
  animation: fadeIn 0.3s ease;

  .mode-card {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 32px 20px;
    border: 2px solid #edeef5;
    border-radius: 16px;
    background: #fff;
    cursor: pointer;
    transition: all 0.2s;
    user-select: none;

    &:hover {
      border-color: #5778ff;
      box-shadow: 0 4px 16px rgba(87, 120, 255, 0.12);
      transform: translateY(-2px);
    }

    &:active {
      transform: translateY(0);
    }
  }
}

// Agent 列表
.empty-state {
  text-align: center;
  padding: 40px 0;
  color: #aaa;
  font-size: 14px;
}

.agent-list {
  width: 100%;
  max-height: 400px;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin: 20px 0;

  .agent-item {
    display: flex;
    align-items: center;
    padding: 16px;
    border-radius: 12px;
    border: 2px solid #edeef5;
    background: #fff;
    cursor: pointer;
    transition: all 0.15s;

    &:hover {
      border-color: #5778ff;
      background: #f8f9ff;
    }

    &.active {
      border-color: #5778ff;
      background: #f0f4ff;
    }
  }
}

// 布局辅助类
.flex-1 {
  flex: 1;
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


