<template>
  <div class="device-item">
    <div class="device-head" style="display: flex;justify-content: space-between;">
      <div style="font-weight: 700;font-size: 18px;text-align: left;color: var(--xr-text-main);">
        {{ device.agentName }}
      </div>
      <div class="device-actions">
        <img src="@/assets/home/delete.png" alt="" style="width: 18px;height: 18px;margin-right: 10px;"
          @click.stop="handleDelete" />
        <el-tooltip class="item" effect="dark" :content="device.systemPrompt" placement="top"
          popper-class="custom-tooltip">
          <img src="@/assets/home/info.png" alt="" style="width: 18px;height: 18px;" />
        </el-tooltip>
      </div>
    </div>
    <div class="device-name">
      {{ $t('home.languageModel') }}：{{ device.llmModelName }}
    </div>
    <div class="device-name">
      {{ $t('home.voiceModel') }}：{{ device.ttsModelName }} ({{ device.ttsVoiceName }})
    </div>
    <div class="device-action-row" style="display: flex;gap: 10px;align-items: center;">
      <div class="settings-btn" @click="handleConfigure">
        {{ $t('home.configureRole') }}
      </div>
      <div v-if="featureStatus.voiceprintRecognition" class="settings-btn" @click="handleVoicePrint">
        {{ $t('home.voiceprintRecognition') }}
      </div>
      <div class="settings-btn" @click="handleDeviceManage">
        {{ $t('home.deviceManagement') }}({{ device.deviceCount }})
      </div>
      <div :class="['settings-btn', { 'disabled-btn': device.memModelId === 'Memory_nomem' }]"
        @click="handleChatHistory">
        <el-tooltip v-if="device.memModelId === 'Memory_nomem'" :content="$t('home.enableMemory')" placement="top">
          <span>{{ $t('home.chatHistory') }}</span>
        </el-tooltip>
        <span v-else>{{ $t('home.chatHistory') }}</span>
      </div>
    </div>
    <div class="version-info">
      <div>{{ $t('home.lastConversation') }}：{{ formattedLastConnectedTime }}</div>
    </div>
  </div>
</template>

<script>
import i18n from '@/i18n';

export default {
  name: 'DeviceItem',
  props: {
    device: { type: Object, required: true },
    featureStatus: { 
      type: Object, 
      default: () => ({
        voiceprintRecognition: false,
        voiceClone: false,
        knowledgeBase: false
      })
    }
  },
  data() {
    return { switchValue: false }
  },
  computed: {
    formattedLastConnectedTime() {
      if (!this.device.lastConnectedAt) return this.$t('home.noConversation');

      const lastTime = new Date(this.device.lastConnectedAt);
      const now = new Date();
      const diffMinutes = Math.floor((now - lastTime) / (1000 * 60));

      if (diffMinutes <= 1) {
        return this.$t('home.justNow');
      } else if (diffMinutes < 60) {
        return this.$t('home.minutesAgo', { minutes: diffMinutes });
      } else if (diffMinutes < 24 * 60) {
        const hours = Math.floor(diffMinutes / 60);
        const minutes = diffMinutes % 60;
        return this.$t('home.hoursAgo', { hours, minutes });
      } else {
        return this.device.lastConnectedAt;
      }
    }
  },
  methods: {
    handleDelete() {
      this.$emit('delete', this.device.agentId)
    },
    handleConfigure() {
      this.$router.push({ path: '/role-config', query: { agentId: this.device.agentId } });
    },
    handleVoicePrint() {
      this.$router.push({ path: '/voice-print', query: { agentId: this.device.agentId } });
    },
    handleDeviceManage() {
      this.$router.push({ path: '/device-management', query: { agentId: this.device.agentId } });
    },
    handleChatHistory() {
      if (this.device.memModelId === 'Memory_nomem') {
        return
      }
      this.$emit('chat-history', { agentId: this.device.agentId, agentName: this.device.agentName })
    }
  }
}
</script>
<style scoped>
.device-item {
  width: 100%;
  min-height: 190px;
  border-radius: 28px;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.98) 0%, rgba(255, 249, 251, 0.96) 100%);
  border: 1px solid rgba(234, 223, 244, 0.92);
  box-shadow: 0 22px 40px rgba(139, 124, 246, 0.10);
  padding: 24px;
  box-sizing: border-box;
  transition: transform 0.25s ease, box-shadow 0.25s ease, border-color 0.25s ease;
}

.device-item:hover {
  transform: translateY(-4px);
  border-color: rgba(139, 124, 246, 0.36);
  box-shadow: 0 28px 48px rgba(139, 124, 246, 0.16);
}

.device-head {
  align-items: flex-start;
  margin-bottom: 14px;
}

.device-actions {
  display: flex;
  align-items: center;
  padding: 6px 8px;
  border-radius: 999px;
  background: rgba(248, 241, 255, 0.9);
}

.device-name {
  margin: 0 0 10px;
  font-weight: 500;
  font-size: 13px;
  color: #6f6780;
  line-height: 1.5;
  text-align: left;
}

.device-action-row {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 16px;
}

.settings-btn {
  font-weight: 600;
  font-size: 12px;
  color: #8b7cf6;
  background: rgba(248, 241, 255, 0.95);
  border: 1px solid rgba(234, 223, 244, 0.95);
  width: auto;
  padding: 0 14px;
  height: 34px;
  line-height: 32px;
  cursor: pointer;
  border-radius: 999px;
  transition: all 0.22s ease;
}

.settings-btn:hover {
  background: linear-gradient(135deg, #8b7cf6, #f6b7c1);
  border-color: transparent;
  color: #fff;
  box-shadow: 0 12px 22px rgba(139, 124, 246, 0.18);
}

.version-info {
  display: flex;
  justify-content: space-between;
  margin-top: 18px;
  font-size: 12px;
  color: #9a90a8;
  font-weight: 500;
  padding-top: 14px;
  border-top: 1px solid rgba(234, 223, 244, 0.72);
}

.disabled-btn {
  background: #efedf3;
  border-color: #e3deea;
  color: #999;
  cursor: not-allowed;
}

.disabled-btn:hover {
  background: #efedf3;
  color: #999;
  border-color: #e3deea;
  box-shadow: none;
}
</style>

<style>
.custom-tooltip {
  max-width: 400px;
  word-break: break-word;
}
</style>