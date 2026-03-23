<template>
  <div class="welcome">
    <!-- 公共头部 -->
    <HeaderBar :devices="devices" @search="handleSearch" @search-reset="handleSearchReset" />
    <el-main style="padding: 20px;display: flex;flex-direction: column;">
      <div>
        <!-- 首页内容 -->
        <div class="add-device">
          <div class="add-device-bg">
            <div class="hero-orb hero-orb-left"></div>
            <div class="hero-orb hero-orb-right"></div>
            <div class="hero-content">
              <div class="hero-copy">
                <div class="cta-kicker">
                  {{ $t('home.ctaTag') }}
                </div>
                <div class="hellow-text">
                  {{ $t('home.greeting') }}
                </div>
                <div class="wish-text">
                  {{ $t('home.wish') }}
                </div>
                <div class="hi-hint">
                  {{ $t('home.ctaGuide') }}
                </div>
              </div>

              <div class="hero-actions">
                <div class="add-device-btn" @click="goToOnboarding">
                  {{ $t('home.addAgent') }}
                </div>
              </div>
            </div>
          </div>
        </div>
        <div class="device-list-container">
          <template v-if="isLoading">
            <div v-for="i in skeletonCount" :key="'skeleton-' + i" class="skeleton-item">
              <div class="skeleton-image"></div>
              <div class="skeleton-content">
                <div class="skeleton-line"></div>
                <div class="skeleton-line-short"></div>
              </div>
            </div>
          </template>

          <template v-else>
            <DeviceItem v-for="(item, index) in devices" :key="index" :device="item" :feature-status="featureStatus" 
              @configure="goToRoleConfig" @deviceManage="handleDeviceManage" @delete="handleDeleteAgent" 
              @chat-history="handleShowChatHistory" />
          </template>
        </div>
      </div>
      <AddWisdomBodyDialog :visible.sync="addDeviceDialogVisible" @confirm="handleWisdomBodyAdded" />
    </el-main>
    <el-footer>
      <version-footer />
    </el-footer>
    <chat-history-dialog :visible.sync="showChatHistory" :agent-id="currentAgentId" :agent-name="currentAgentName" />
  </div>

</template>

<script>
import Api from '@/apis/api';
import AddWisdomBodyDialog from '@/components/AddWisdomBodyDialog.vue';
import ChatHistoryDialog from '@/components/ChatHistoryDialog.vue';
import DeviceItem from '@/components/DeviceItem.vue';
import HeaderBar from '@/components/HeaderBar.vue';
import VersionFooter from '@/components/VersionFooter.vue';
import featureManager from '@/utils/featureManager';

export default {
  name: 'HomePage',
  components: { DeviceItem, AddWisdomBodyDialog, HeaderBar, VersionFooter, ChatHistoryDialog },
  data() {
    return {
      addDeviceDialogVisible: false,
      devices: [],
      originalDevices: [],
      isSearching: false,
      searchRegex: null,
      isLoading: true,
      skeletonCount: localStorage.getItem('skeletonCount') || 8,
      showChatHistory: false,
      currentAgentId: '',
      currentAgentName: '',
      // 功能状态
      featureStatus: {
        voiceprintRecognition: false,
        voiceClone: false,
        knowledgeBase: false
      }
    }
  },

  async mounted() {
    this.fetchAgentList();
    await this.loadFeatureStatus();
  },

  methods: {
    // 加载功能状态
    async loadFeatureStatus() {
      await featureManager.waitForInitialization();
      const config = featureManager.getConfig();
      this.featureStatus = {
        voiceprintRecognition: config.voiceprintRecognition,
        voiceClone: config.voiceClone,
        knowledgeBase: config.knowledgeBase
      };
    },
    
    showAddDialog() {
      this.addDeviceDialogVisible = true
    },
    goToRoleConfig() {
      // 点击配置角色后跳转到角色配置页
      this.$router.push('/role-config')
    },
    goToOnboarding() {
      // 快速开始 - 进入引导页面
      this.$router.push('/onboarding')
    },
    handleWisdomBodyAdded(res) {
      this.fetchAgentList();
      this.addDeviceDialogVisible = false;
    },
    handleDeviceManage() {
      this.$router.push('/device-management');
    },
    handleSearch(keyword) {
      this.isSearching = true;
      this.isLoading = true;
      // 检测MAC地址格式：包含4个冒号
      const isMac = /^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$/.test(keyword)
      const searchType = isMac ? 'mac' : 'name';
      Api.agent.searchAgent(keyword, searchType, ({ data }) => {
        if (data?.data) {
          this.devices = data.data.map(item => ({
            ...item,
            agentId: item.id
          }));
        }
        this.isLoading = false;
      }, (error) => {
        console.error('搜索智能体失败:', error);
        this.isLoading = false;
        this.$message.error(this.$t('message.searchFailed'));
      });
    },
    handleSearchReset() {
      this.isSearching = false;
      // 直接将原始设备列表赋值给显示设备列表，避免重新加载数据
      this.devices = [...this.originalDevices];
    },

    // 搜索更新智能体列表
    handleSearchResult(filteredList) {
      this.devices = filteredList; // 更新设备列表
    },
    // 获取智能体列表
    fetchAgentList() {
      this.isLoading = true;
      Api.agent.getAgentList(({ data }) => {
        if (data?.data) {
          this.originalDevices = data.data.map(item => ({
            ...item,
            agentId: item.id
          }));

          // 动态设置骨架屏数量（可选）
          this.skeletonCount = Math.min(
            Math.max(this.originalDevices.length, 3), // 最少3个
            10 // 最多10个
          );

          this.handleSearchReset();
        }
        this.isLoading = false;
      }, (error) => {
        console.error('Failed to fetch agent list:', error);
        this.isLoading = false;
      });
    },
    // 删除智能体
    handleDeleteAgent(agentId) {
      this.$confirm(this.$t('home.confirmDeleteAgent'), '提示', {
        confirmButtonText: this.$t('button.ok'),
        cancelButtonText: this.$t('button.cancel'),
        type: 'warning'
      }).then(() => {
        Api.agent.deleteAgent(agentId, (res) => {
          if (res.data.code === 0) {
            this.$message.success({
              message: this.$t('home.deleteSuccess'),
              showClose: true
            });
            this.fetchAgentList(); // 刷新列表
          } else {
            this.$message.error({
              message: res.data.msg || this.$t('home.deleteFailed'),
              showClose: true
            });
          }
        });
      }).catch(() => { });
    },
    handleShowChatHistory({ agentId, agentName }) {
      this.currentAgentId = agentId;
      this.currentAgentName = agentName;
      this.showChatHistory = true;
    }
  }
}
</script>

<style scoped>
.welcome {
  min-width: 900px;
  min-height: 506px;
  height: 100vh;
  display: flex;
  flex-direction: column;
  background: linear-gradient(145deg, #fff8f6, #f8f1ff);
  background-size: cover;
  /* 确保背景图像覆盖整个元素 */
  background-position: center;
  /* 从顶部中心对齐 */
  -webkit-background-size: cover;
  /* 兼容老版本WebKit浏览器 */
  -o-background-size: cover;
  /* 兼容老版本Opera浏览器 */
}

.add-device {
  height: 236px;
  border-radius: 30px;
  position: relative;
  overflow: hidden;
  border: 1px solid rgba(255, 255, 255, 0.72);
  box-shadow: 0 28px 60px rgba(139, 124, 246, 0.16);
  background: linear-gradient(135deg, #fffdfd 0%, #fff6f7 26%, #f8f1ff 63%, #fff4ef 100%);
}

.add-device-bg {
  width: 100%;
  height: 100%;
  text-align: left;
  background:
    radial-gradient(260px 220px at 86% 22%, rgba(246, 183, 193, 0.24), rgba(246, 183, 193, 0) 72%),
    radial-gradient(220px 200px at 90% 74%, rgba(139, 124, 246, 0.20), rgba(139, 124, 246, 0) 74%),
    linear-gradient(115deg, #f7fbff 0%, #eef4ff 45%, #f8f1ff 100%);
  overflow: hidden;
  position: relative;
  padding: 0;
  box-sizing: border-box;

  &::before {
    content: '';
    position: absolute;
    top: -24px;
    right: 8%;
    width: 560px;
    height: 320px;
    border-radius: 50%;
    border: 1px solid rgba(255, 255, 255, 0.26);
    opacity: 0.5;
    pointer-events: none;
    z-index: 0;
  }

  &::after {
    content: '';
    position: absolute;
    top: 0;
    right: 0;
    width: 38%;
    height: 100%;
    background: linear-gradient(90deg, rgba(255, 251, 252, 0.04) 0%, rgba(255, 251, 252, 0.16) 100%);
    pointer-events: none;
    z-index: 1;
  }
}

.hero-content {
  position: relative;
  z-index: 2;
  width: 78%;
  height: 100%;
  margin: 0 auto;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 28px;
}

.hero-copy {
  flex: 1;
  min-width: 0;
  max-width: 660px;
}

.hero-actions {
  flex: 0 0 auto;
  display: flex;
  align-items: center;
  justify-content: flex-end;
  margin-left: auto;
  transform: translateX(20px);
}

.hellow-text {
  color: #4b4453;
  margin-top: 8px;
  font-size: 44px;
  font-weight: 700;
  line-height: 1.15;
  text-shadow: 0 6px 18px rgba(255, 255, 255, 0.30);
  letter-spacing: 0;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.wish-text {
  margin-top: 6px;
  color: #5a5367;
  font-size: 18px;
  font-weight: 600;
  line-height: 1.3;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.hi-hint {
  font-weight: 500;
  font-size: 13px;
  text-align: left;
  color: #8f879f;
  margin-top: 6px;
  letter-spacing: 0.02em;
}

.hero-orb {
  position: absolute;
  border-radius: 999px;
  filter: blur(8px);
  pointer-events: none;
}

.hero-orb-left {
  left: -18px;
  top: -14px;
  width: 140px;
  height: 140px;
  background: radial-gradient(circle, rgba(246, 183, 193, 0.22), rgba(246, 183, 193, 0));
}

.hero-orb-right {
  right: 78px;
  top: 20px;
  width: 170px;
  height: 170px;
  background: radial-gradient(circle, rgba(139, 124, 246, 0.10), rgba(139, 124, 246, 0));
}

.add-device-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  margin-top: 30px;
  cursor: pointer;
  min-width: 210px;
  height: 56px;
  border-radius: 999px;
  padding: 0 34px;
  background: linear-gradient(135deg, #8b7cf6, #f6b7c1);
  color: #fff;
  font-size: 19px;
  font-weight: 600;
  letter-spacing: 0.01em;
  transition: transform 0.2s ease;
  box-shadow: 0 16px 28px rgba(139, 124, 246, 0.28);
  transition: box-shadow 0.2s ease, transform 0.2s ease;

  &:hover {
    transform: translateY(-1px);
    box-shadow: 0 18px 30px rgba(139, 124, 246, 0.32);
  }
}

.cta-kicker {
  display: inline-flex;
  align-items: center;
  margin-top: 0;
  padding: 4px 10px;
  border-radius: 999px;
  background: rgba(139, 124, 246, 0.08);
  border: 1px solid rgba(139, 124, 246, 0.16);
  color: #8f86a5;
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0.01em;
}

@media (max-width: 992px) {
  .add-device {
    height: auto;
    min-height: 220px;
    border-radius: 24px;
  }

  .add-device-bg {
    padding: 20px 16px 22px;

    &::before,
    &::after {
      display: none;
    }
  }

  .hero-orb {
    display: none;
  }

  .hero-content {
    width: 100%;
    min-width: 0;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 12px;
  }

  .hero-copy {
    width: 100%;
    max-width: 100%;
    text-align: center;
  }

  .cta-kicker {
    display: none;
  }

  .hellow-text {
    font-size: 28px;
    line-height: 1.2;
    white-space: normal;
  }

  .wish-text {
    margin-top: 8px;
    font-size: 16px;
    line-height: 1.35;
    white-space: normal;
  }

  .hi-hint {
    margin-top: 8px;
    font-size: 13px;
    text-align: center;
  }

  .hero-actions {
    transform: none;
    width: 100%;
    justify-content: center;
  }

  .add-device-btn {
    margin-top: 4px;
    min-width: 200px;
    height: 52px;
    font-size: 18px;
    font-weight: 500;
    padding: 0 28px;
  }
}

.device-list-container {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(340px, 1fr));
  gap: 22px;
  padding: 32px 0 18px;
}

/* 在 DeviceItem.vue 的样式中 */
.device-item {
  margin: 0 !important;
  /* 避免冲突 */
  width: auto !important;
}

.footer {
  font-size: 12px;
  font-weight: 400;
  margin-top: auto;
  padding-top: 30px;
  color: #8a8394;
  text-align: center;
  /* 居中显示 */
}

/* 骨架屏动画 */
@keyframes shimmer {
  100% {
    transform: translateX(100%);
  }
}

.skeleton-item {
  background: rgba(255, 255, 255, 0.94);
  border: 1px solid rgba(234, 223, 244, 0.88);
  border-radius: 24px;
  padding: 22px;
  height: 164px;
  box-shadow: 0 16px 36px rgba(139, 124, 246, 0.08);
  position: relative;
  overflow: hidden;
}

.skeleton-image {
  width: 80px;
  height: 80px;
  background: #f8f1ff;
  border-radius: 4px;
  float: left;
  position: relative;
  overflow: hidden;
}

.skeleton-content {
  margin-left: 100px;
}

.skeleton-line {
  height: 16px;
  background: #f8f1ff;
  border-radius: 4px;
  margin-bottom: 12px;
  width: 70%;
  position: relative;
  overflow: hidden;
}

.skeleton-line-short {
  height: 12px;
  background: #f8f1ff;
  border-radius: 4px;
  width: 50%;
}

.skeleton-item::after {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  width: 50%;
  height: 100%;
  background: linear-gradient(90deg,
      rgba(255, 255, 255, 0),
      rgba(255, 255, 255, 0.3),
      rgba(255, 255, 255, 0));
  animation: shimmer 1.5s infinite;
}
</style>