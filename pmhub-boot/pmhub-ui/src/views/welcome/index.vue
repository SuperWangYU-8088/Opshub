<template>
  <main class="welcome-page">
    <header class="welcome-header">
      <button class="brand" type="button" aria-label="OpsHub 首页" @click="scrollToTop">
        <img :src="logo" alt="OpsHub" />
        <span>OpsHub</span>
      </button>
      <nav class="welcome-nav" aria-label="主页导航">
        <button type="button" @click="scrollTo('workflow')">协作流程</button>
        <button type="button" @click="scrollTo('capabilities')">平台能力</button>
      </nav>
      <el-button data-testid="portal-login" class="header-action" type="primary" icon="el-icon-right" @click="enterPlatform">
        {{ entryLabel }}
      </el-button>
    </header>

    <section class="welcome-hero">
      <div class="hero-shade" />
      <div class="hero-content">
        <p class="hero-kicker">运维协作与变更管理</p>
        <h1>OpsHub</h1>
        <p class="hero-summary">让应用、工单、审批、执行、验证和审计在同一条流程中完成。</p>
        <div class="hero-scope" aria-label="平台核心范围">
          <span>应用管理</span>
          <i />
          <span>运维工单</span>
          <i />
          <span>变更审批</span>
          <i />
          <span>操作审计</span>
        </div>
        <el-button class="hero-action" type="primary" icon="el-icon-right" @click="enterPlatform">
          {{ entryLabel }}
        </el-button>
      </div>
      <button class="hero-next" type="button" aria-label="查看协作流程" @click="scrollTo('workflow')">
        <i class="el-icon-arrow-down" />
      </button>
    </section>

    <section id="workflow" class="workflow-band">
      <div class="section-inner">
        <div class="section-heading">
          <p>标准闭环</p>
          <h2>从申请到关闭，每一步都有责任人和记录</h2>
        </div>
        <ol class="workflow-track">
          <li v-for="(step, index) in workflow" :key="step">
            <span class="step-index">{{ index + 1 }}</span>
            <strong>{{ step }}</strong>
          </li>
        </ol>
      </div>
    </section>

    <section id="capabilities" class="capability-band">
      <div class="section-inner">
        <div class="section-heading capability-heading">
          <p>核心工作区</p>
          <h2>围绕真实运维协作组织信息</h2>
        </div>
        <div class="capability-grid">
          <article v-for="item in capabilities" :key="item.title" class="capability-item">
            <i :class="item.icon" />
            <h3>{{ item.title }}</h3>
            <p>{{ item.description }}</p>
          </article>
        </div>
      </div>
    </section>

    <section class="portal-band">
      <div class="section-inner portal-content">
        <div>
          <p>OpsHub 运维协作平台</p>
          <h2>进入工作台，处理今天的工单与审批</h2>
        </div>
        <el-button type="primary" icon="el-icon-right" @click="enterPlatform">{{ entryLabel }}</el-button>
      </div>
    </section>

    <footer class="welcome-footer">
      <span>OpsHub</span>
      <span>Copyright © 2026 OpsHub</span>
    </footer>
  </main>
</template>

<script>
import { getToken } from "@/utils/auth"
import logo from "@/assets/logo/logo.png"

export default {
  name: "Welcome",
  data() {
    return {
      logo,
      workflow: ["创建应用", "提交工单", "变更审批", "执行变更", "业务验证", "关闭工单"],
      capabilities: [
        {
          title: "应用管理",
          description: "集中维护应用负责人、成员、运行环境和关联资料。",
          icon: "el-icon-s-grid",
        },
        {
          title: "运维工单",
          description: "统一承载发布、变更、巡检和故障处理任务。",
          icon: "el-icon-tickets",
        },
        {
          title: "变更审批",
          description: "将生产发布、数据库变更和权限申请纳入审批。",
          icon: "el-icon-s-check",
        },
        {
          title: "文档与审计",
          description: "保留执行附件、处理记录和关键操作审计。",
          icon: "el-icon-document-checked",
        },
      ],
    }
  },
  computed: {
    entryLabel() {
      return getToken() ? "进入工作台" : "登录平台"
    },
  },
  methods: {
    enterPlatform() {
      this.$router.push(getToken() ? "/index" : { path: "/login", query: { redirect: "/index" } })
    },
    scrollTo(id) {
      const target = document.getElementById(id)
      if (target) target.scrollIntoView({ behavior: "smooth", block: "start" })
    },
    scrollToTop() {
      window.scrollTo({ top: 0, behavior: "smooth" })
    },
  },
}
</script>

<style lang="scss" scoped>
.welcome-page {
  min-height: 100%;
  background: #f7f9fc;
  color: #172033;
  letter-spacing: 0;
}

.welcome-header {
  position: absolute;
  z-index: 4;
  top: 0;
  left: 0;
  right: 0;
  height: 72px;
  padding: 0 6vw;
  display: grid;
  grid-template-columns: 1fr auto 1fr;
  align-items: center;
  border-bottom: 1px solid rgba(255, 255, 255, 0.22);
  background: rgba(11, 20, 34, 0.9);
  box-shadow: 0 8px 24px rgba(6, 12, 22, 0.12);
  backdrop-filter: blur(10px);
  color: #fff;
}

.brand {
  justify-self: start;
  display: inline-flex;
  align-items: center;
  gap: 12px;
  padding: 0;
  border: 0;
  background: transparent;
  color: inherit;
  cursor: pointer;
  font-size: 20px;
  font-weight: 700;
  letter-spacing: 0;
}

.brand img {
  width: 38px;
  height: 38px;
  object-fit: contain;
}

.welcome-nav {
  display: flex;
  align-items: center;
  gap: 34px;
}

.welcome-nav button {
  padding: 8px 0;
  border: 0;
  background: transparent;
  color: rgba(255, 255, 255, 0.82);
  cursor: pointer;
  font-size: 14px;
  letter-spacing: 0;
}

.welcome-nav button:hover {
  color: #fff;
}

.header-action {
  justify-self: end;
  border-radius: 4px;
  box-shadow: 0 8px 22px rgba(29, 99, 213, 0.24);
}

.welcome-hero {
  position: relative;
  height: calc(100vh - 64px);
  min-height: 580px;
  max-height: 820px;
  display: flex;
  align-items: center;
  overflow: hidden;
  background-image: url("../../assets/images/login-background-ops.jpg");
  background-size: cover;
  background-position: center 46%;
}

.hero-shade {
  position: absolute;
  inset: 0;
  background: rgba(8, 18, 32, 0.62);
}

.hero-content {
  position: relative;
  z-index: 2;
  box-sizing: border-box;
  width: min(720px, 86vw);
  margin-left: 9vw;
  padding: 38px 0 0 28px;
  border-left: 3px solid #62c7a5;
  color: #fff;
}

.hero-kicker,
.section-heading > p,
.portal-content > div > p {
  margin: 0 0 14px;
  color: #62c7a5;
  font-size: 14px;
  font-weight: 700;
  letter-spacing: 0;
}

.hero-content h1 {
  margin: 0;
  font-size: 64px;
  font-weight: 600;
  line-height: 1.08;
  letter-spacing: 0;
}

.hero-summary {
  max-width: 630px;
  margin: 24px 0 20px;
  color: rgba(255, 255, 255, 0.88);
  font-size: 20px;
  line-height: 1.7;
  letter-spacing: 0;
}

.hero-scope {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 13px;
  width: fit-content;
  max-width: 100%;
  margin-bottom: 32px;
  padding-top: 16px;
  border-top: 1px solid rgba(255, 255, 255, 0.22);
  color: rgba(255, 255, 255, 0.72);
  font-size: 14px;
}

.hero-scope i {
  width: 3px;
  height: 3px;
  background: #62c7a5;
}

.hero-action {
  min-width: 148px;
  height: 44px;
  border-radius: 4px;
  box-shadow: 0 10px 24px rgba(29, 99, 213, 0.28);
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.hero-action:hover {
  transform: translateY(-1px);
  box-shadow: 0 12px 28px rgba(29, 99, 213, 0.34);
}

.hero-next {
  position: absolute;
  z-index: 2;
  left: 50%;
  bottom: 22px;
  width: 40px;
  height: 40px;
  margin-left: -20px;
  border: 1px solid rgba(255, 255, 255, 0.5);
  border-radius: 50%;
  background: transparent;
  color: #fff;
  cursor: pointer;
  font-size: 18px;
}

.workflow-band,
.capability-band,
.portal-band {
  scroll-margin-top: 20px;
}

.workflow-band {
  padding: 88px 0 96px;
  background: #fff;
}

.section-inner {
  width: min(1180px, 88vw);
  margin: 0 auto;
}

.section-heading {
  max-width: 720px;
  margin-bottom: 54px;
  padding-left: 20px;
  border-left: 3px solid #62c7a5;
}

.section-heading h2,
.portal-content h2 {
  margin: 0;
  color: #172033;
  font-size: 32px;
  line-height: 1.45;
  letter-spacing: 0;
}

.workflow-track {
  position: relative;
  display: grid;
  grid-template-columns: repeat(6, minmax(0, 1fr));
  gap: 0;
  margin: 0;
  padding: 0;
  list-style: none;
}

.workflow-track::before {
  content: "";
  position: absolute;
  top: 20px;
  left: 8%;
  right: 8%;
  height: 1px;
  background: #cbd5e1;
}

.workflow-track li {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 16px;
  color: #364152;
  font-size: 15px;
}

.step-index {
  z-index: 1;
  display: grid;
  place-items: center;
  width: 40px;
  height: 40px;
  border: 1px solid #9fb0c4;
  border-radius: 50%;
  background: #fff;
  color: #1d63d5;
  font-weight: 700;
}

.capability-band {
  padding: 88px 0 96px;
  border-top: 1px solid #e5eaf0;
  background: #f7f9fc;
}

.capability-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  border-top: 1px solid #dbe2ea;
  border-bottom: 1px solid #dbe2ea;
}

.capability-item {
  min-height: 220px;
  padding: 38px 30px;
  border-right: 1px solid #dbe2ea;
  transition: background-color 0.2s ease;
}

.capability-item:last-child {
  border-right: 0;
}

.capability-item:hover {
  background: #fff;
}

.capability-item > i {
  display: grid;
  place-items: center;
  width: 44px;
  height: 44px;
  border: 1px solid #dbe8f8;
  border-radius: 4px;
  background: #edf4fc;
  color: #1d63d5;
  font-size: 24px;
}

.capability-item h3 {
  margin: 24px 0 12px;
  font-size: 19px;
  letter-spacing: 0;
}

.capability-item p {
  margin: 0;
  color: #657286;
  font-size: 14px;
  line-height: 1.8;
}

.portal-band {
  padding: 62px 0;
  background: #172033;
  color: #fff;
}

.portal-content {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 32px;
}

.portal-content h2 {
  color: #fff;
}

.portal-content .el-button {
  flex: 0 0 auto;
  min-width: 148px;
  height: 44px;
  border-radius: 4px;
}

.welcome-footer {
  min-height: 72px;
  padding: 0 6vw;
  display: flex;
  align-items: center;
  justify-content: space-between;
  background: #0f1724;
  color: #8f9bad;
  font-size: 13px;
}

@media (max-width: 900px) {
  .welcome-header {
    grid-template-columns: 1fr auto;
    padding: 0 5vw;
  }

  .welcome-nav {
    display: none;
  }

  .hero-content {
    margin-left: 6vw;
  }

  .hero-content h1 {
    font-size: 50px;
  }

  .hero-summary {
    font-size: 19px;
  }

  .workflow-track {
    grid-template-columns: repeat(3, minmax(0, 1fr));
    row-gap: 36px;
  }

  .workflow-track::before {
    display: none;
  }

  .capability-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .capability-item:nth-child(2) {
    border-right: 0;
  }

  .capability-item:nth-child(-n + 2) {
    border-bottom: 1px solid #dbe2ea;
  }
}

@media (max-width: 600px) {
  .welcome-header {
    height: 64px;
  }

  .brand {
    font-size: 18px;
  }

  .brand img {
    width: 34px;
    height: 34px;
  }

  .header-action {
    padding: 10px 12px;
  }

  .welcome-hero {
    height: calc(100svh - 48px);
    min-height: 540px;
    background-position: 43% center;
  }

  .hero-content {
    width: 88vw;
    margin: 0 auto;
    padding: 42px 0 0 20px;
  }

  .hero-content h1 {
    font-size: 44px;
  }

  .hero-summary {
    margin-top: 20px;
    font-size: 18px;
    line-height: 1.65;
  }

  .hero-scope {
    max-width: 330px;
    gap: 10px;
  }

  .workflow-band,
  .capability-band {
    padding: 64px 0 72px;
  }

  .section-heading {
    margin-bottom: 40px;
  }

  .section-heading h2,
  .portal-content h2 {
    font-size: 25px;
  }

  .workflow-track {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .capability-grid {
    grid-template-columns: 1fr;
  }

  .capability-item,
  .capability-item:nth-child(2) {
    min-height: auto;
    border-right: 0;
    border-bottom: 1px solid #dbe2ea;
  }

  .capability-item:last-child {
    border-bottom: 0;
  }

  .portal-content {
    align-items: flex-start;
    flex-direction: column;
  }

  .welcome-footer {
    min-height: 88px;
    align-items: flex-start;
    justify-content: center;
    flex-direction: column;
    gap: 8px;
  }
}
</style>
