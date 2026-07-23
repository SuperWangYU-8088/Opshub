<template>
  <div v-loading="loading" class="app-container ops-dashboard">
    <div class="dashboard-grid">
      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>我的应用</span>
            <el-button type="text" @click="link('/pmhub-project/my-project')">全部应用</el-button>
          </div>
        </template>
        <div class="metric">{{ applicationCount }}</div>
        <div v-if="applicationList.length" class="application-list">
          <button
            v-for="item in applicationList"
            :key="item.projectId"
            type="button"
            class="application-item"
            @click="openApplication(item.projectId)"
          >
            <span class="application-name">{{ item.projectName }}</span>
            <span class="application-owner">{{ item.nickName || "未设置负责人" }}</span>
          </button>
        </div>
        <el-empty v-else :image-size="64" description="暂无应用" />
      </el-card>

      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>待处理工单</span>
            <el-button type="text" @click="link('/pmhub-project/my-task')">全部工单</el-button>
          </div>
        </template>
        <div class="metric">{{ pendingWorkOrders.length }}</div>
        <el-table
          v-if="pendingWorkOrders.length"
          :data="pendingWorkOrders"
          :show-header="false"
          size="mini"
          @row-click="openWorkOrder"
        >
          <el-table-column prop="taskName" show-overflow-tooltip />
          <el-table-column prop="stageName" width="90" show-overflow-tooltip />
          <el-table-column prop="statusName" width="80" align="right" />
        </el-table>
        <el-empty v-else :image-size="64" description="暂无待处理工单" />
      </el-card>

      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>待办审批</span>
            <el-button v-if="canViewApproval" type="text" @click="link('/work/todo')">审批中心</el-button>
          </div>
        </template>
        <div class="metric">{{ pendingApprovalTotal }}</div>
        <el-table
          v-if="pendingApprovals.length"
          :data="pendingApprovals"
          :show-header="false"
          size="mini"
          @row-click="openApproval"
        >
          <el-table-column prop="procDefName" show-overflow-tooltip />
          <el-table-column prop="taskName" width="100" show-overflow-tooltip />
          <el-table-column prop="createTime" width="150" align="right" show-overflow-tooltip />
        </el-table>
        <el-empty
          v-else
          :image-size="64"
          :description="canViewApproval ? '暂无待办审批' : '当前账号无审批权限'"
        />
      </el-card>

      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>今日计划变更</span>
            <el-button type="text" @click="link('/pmhub-project/my-task')">查看计划</el-button>
          </div>
        </template>
        <div class="metric">{{ todayPlannedWorkOrders.length }}</div>
        <el-table
          v-if="todayPlannedWorkOrders.length"
          :data="todayPlannedWorkOrders"
          :show-header="false"
          size="mini"
          @row-click="openWorkOrder"
        >
          <el-table-column prop="taskName" show-overflow-tooltip />
          <el-table-column prop="projectName" width="110" show-overflow-tooltip />
          <el-table-column prop="beginTime" width="150" align="right" show-overflow-tooltip />
        </el-table>
        <el-empty v-else :image-size="64" description="今日暂无计划变更" />
      </el-card>

      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>最近完成工单</span>
            <el-button type="text" @click="link('/pmhub-project/my-task')">全部工单</el-button>
          </div>
        </template>
        <div class="metric">{{ completedWorkOrders.length }}</div>
        <el-table
          v-if="completedWorkOrders.length"
          :data="completedWorkOrders"
          :show-header="false"
          size="mini"
          @row-click="openWorkOrder"
        >
          <el-table-column prop="taskName" show-overflow-tooltip />
          <el-table-column prop="projectName" width="110" show-overflow-tooltip />
          <el-table-column prop="updatedTime" width="150" align="right" show-overflow-tooltip />
        </el-table>
        <el-empty v-else :image-size="64" description="暂无已完成工单" />
      </el-card>

      <el-card shadow="never" class="dashboard-panel">
        <template slot="header">
          <div class="panel-header">
            <span>最近操作记录</span>
            <el-button v-if="canViewAudit" type="text" @click="link('/system/log/operlog')">审计中心</el-button>
          </div>
        </template>
        <div class="metric">{{ operationTotal }}</div>
        <div v-if="operationRecords.length" class="operation-list">
          <div v-for="item in operationRecords" :key="item.id" class="operation-item">
            <div class="operation-main">
              <span>{{ item.nickName || item.createdBy }}</span>
              <span>{{ formatOperation(item.remark) }}</span>
            </div>
            <span class="operation-time">{{ item.createdTime }}</span>
          </div>
        </div>
        <el-empty v-else :image-size="64" description="暂无操作记录" />
      </el-card>
    </div>
  </div>
</template>

<script>
import { getStatisticsApi, getProjectDoingApi, getProjectListApi, getMyTaskListApi } from '@/api/dashboard/index.js'
import { getProjectLogListApi } from '@/api/pmhub-project/my-project.js'
import { listTodoProcess } from '@/api/workflow/process'

export default {
  name: 'Index',
  data() {
    return {
      loading: false,
      applicationCount: 0,
      applicationList: [],
      pendingWorkOrders: [],
      pendingApprovals: [],
      pendingApprovalTotal: 0,
      todayPlannedWorkOrders: [],
      completedWorkOrders: [],
      operationRecords: [],
      operationTotal: 0
    }
  },
  computed: {
    permissions() {
      return this.$store.getters.permissions || []
    },
    canViewApproval() {
      return this.hasPermission('workflow:process:todoList')
    },
    canViewAudit() {
      return this.hasPermission('monitor:operlog:list')
    }
  },
  mounted() {
    this.loadDashboard()
  },
  methods: {
    hasPermission(permission) {
      return this.permissions.includes('*:*:*') || this.permissions.includes(permission)
    },
    link(path) {
      this.$router.push(path)
    },
    openApplication(projectId) {
      this.$router.push({ path: '/pmhub-project/my-project/info', query: { projectId }})
    },
    openWorkOrder(row) {
      this.$router.push({ path: '/pmhub-project/my-task/info', query: { taskId: row.taskId }})
    },
    openApproval(row) {
      this.$router.push({
        path: '/workflow/process/detail/' + row.procInsId,
        query: {
          definitionId: row.procDefId,
          deployId: row.deployId,
          taskId: row.taskId,
          finished: true
        }
      })
    },
    isToday(value) {
      if (!value) return false
      const today = new Date()
      const target = new Date(value.replace(/-/g, '/'))
      return (
        target.getFullYear() === today.getFullYear() &&
        target.getMonth() === today.getMonth() &&
        target.getDate() === today.getDate()
      )
    },
    formatOperation(value) {
      return String(value || '')
        .replace(/项目文件/g, '应用附件')
        .replace(/项目/g, '应用')
        .replace(/任务/g, '工单')
        .replace(/评论/g, '处理记录')
    },
    async loadApplications() {
      const [statistics, doing, selectable] = await Promise.all([
        getStatisticsApi(),
        getProjectDoingApi(),
        getProjectListApi()
      ])
      this.applicationCount = Number(statistics.data.projectNum || 0)
      const runningApplications = doing.data || []
      this.applicationList = (runningApplications.length ? runningApplications : selectable.data || []).slice(0, 5)
      const firstApplication = (selectable.data || [])[0]
      if (firstApplication && this.hasPermission('project:log:list')) {
        await this.loadOperationRecords(firstApplication.projectId)
      }
    },
    async loadWorkOrders() {
      const response = await getMyTaskListApi({ pageNum: 1, pageSize: 100, type: 1 })
      const workOrders = response.data.list || []
      this.pendingWorkOrders = workOrders
        .filter((item) => item.executeStatus !== 2 && item.status !== 2)
        .slice(0, 5)
      this.todayPlannedWorkOrders = workOrders
        .filter((item) => this.isToday(item.beginTime))
        .slice(0, 5)
      this.completedWorkOrders = workOrders
        .filter((item) => item.executeStatus === 2 || item.status === 2)
        .sort((a, b) => String(b.updatedTime || '').localeCompare(String(a.updatedTime || '')))
        .slice(0, 5)
    },
    async loadApprovals() {
      if (!this.canViewApproval) return
      const response = await listTodoProcess({ pageNum: 1, pageSize: 5 })
      this.pendingApprovals = response.rows || []
      this.pendingApprovalTotal = Number(response.total || 0)
    },
    async loadOperationRecords(projectId) {
      const response = await getProjectLogListApi({ pageNum: 1, pageSize: 5, projectId })
      this.operationRecords = response.data.list || []
      this.operationTotal = Number(response.data.total || 0)
    },
    async loadDashboard() {
      this.loading = true
      const ignoreFailure = (request) => request.catch(() => undefined)
      await Promise.all([
        ignoreFailure(this.loadApplications()),
        ignoreFailure(this.loadWorkOrders()),
        ignoreFailure(this.loadApprovals())
      ])
      this.loading = false
    }
  }
}
</script>

<style scoped lang="scss">
.ops-dashboard {
  background: #f5f7fa;
  min-height: calc(100vh - 84px);
}

.dashboard-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 16px;
}

.dashboard-panel {
  min-height: 300px;

  ::v-deep .el-card__header {
    padding: 14px 18px;
  }

  ::v-deep .el-card__body {
    padding: 14px 18px 18px;
  }

  ::v-deep .el-table::before {
    display: none;
  }

  ::v-deep .el-table__row {
    cursor: pointer;
  }
}

.panel-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 28px;
  font-weight: 600;
}

.metric {
  height: 42px;
  margin-bottom: 8px;
  color: #303133;
  font-size: 30px;
  line-height: 42px;
  font-weight: 600;
}

.application-list,
.operation-list {
  display: flex;
  flex-direction: column;
}

.application-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  height: 36px;
  padding: 0;
  border: 0;
  border-bottom: 1px solid #ebeef5;
  color: #303133;
  background: transparent;
  cursor: pointer;
  font: inherit;
  text-align: left;
}

.application-item:hover {
  color: #409eff;
}

.application-name {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.application-owner,
.operation-time {
  flex: 0 0 auto;
  margin-left: 12px;
  color: #909399;
  font-size: 12px;
}

.operation-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 36px;
  border-bottom: 1px solid #ebeef5;
}

.operation-main {
  display: flex;
  min-width: 0;
  gap: 8px;
  overflow: hidden;
  color: #303133;
  font-size: 13px;
  white-space: nowrap;
  text-overflow: ellipsis;
}

@media (max-width: 1280px) {
  .dashboard-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 768px) {
  .dashboard-grid {
    grid-template-columns: minmax(0, 1fr);
  }
}
</style>
