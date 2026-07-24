<template>
  <div class="app-container" v-loading="loading">
    <!-- search-wrapper 模块 -->
    <el-card shadow="never" class="search-wrapper">
      <el-form ref="searchFormRef" :inline="true" :model="searchData">
        <el-form-item prop="workOrderNo" label="工单编号">
          <el-input v-model="searchData.workOrderNo" placeholder="请输入工单编号" />
        </el-form-item>
        <el-form-item prop="taskName" label="工单名称">
          <el-input v-model="searchData.taskName" placeholder="请输入工单名称" />
        </el-form-item>
        <el-form-item prop="projectId" label="所属应用">
          <el-select
            v-model="searchData.projectId"
            placeholder="请选择"
            @change="changeSearchProject"
            :disabled="isProjectInfo"
            filterable
          >
            <el-option
              v-for="(item, index) in [{ projectName: '全部应用', projectId: undefined }, ...projectOptions]"
              :key="index"
              :label="item.projectName"
              :value="item.projectId"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="stageCode" label="运行环境">
          <el-select
            v-model="searchData.stageCode"
            placeholder="请先选择所属应用"
            :disabled="searchData.projectId === undefined"
          >
            <el-option
              v-for="(item, index) in stageCodeOptions"
              :key="index"
              :label="item.stageName"
              :value="item.stageCode"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="executor" label="执行人">
          <el-input v-model="searchData.executor" placeholder="请输入" />
        </el-form-item>
        <el-form-item prop="createdBy" label="创建人">
          <el-input v-model="searchData.createdBy" placeholder="请输入" />
        </el-form-item>
        <el-form-item prop="executeStatus" label="执行状态">
          <el-select v-model="searchData.executeStatus" placeholder="请选择">
            <el-option
              v-for="(item, index) in executeStatusOptions"
              :key="index"
              :label="item.label"
              :value="item.value"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="status" label="工单状态">
          <el-select v-model="searchData.status" placeholder="请选择">
            <el-option v-for="(item, index) in statusOptions" :key="index" :label="item.label" :value="item.value">
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="taskPriority" label="优先级">
          <el-select v-model="searchData.taskPriority" placeholder="请选择">
            <el-option
              v-for="(item, index) in [{ label: '全部优先级', value: undefined }, ...taskPriorityOptions]"
              :key="index"
              :label="item.label"
              :value="item.value"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="workOrderType" label="工单类型">
          <el-select v-model="searchData.workOrderType" placeholder="请选择">
            <el-option label="全部类型" :value="undefined" />
            <el-option label="发布工单" value="release" />
            <el-option label="变更工单" value="change" />
            <el-option label="巡检工单" value="inspection" />
            <el-option label="故障工单" value="incident" />
          </el-select>
        </el-form-item>
        <el-form-item prop="riskLevel" label="风险等级">
          <el-select v-model="searchData.riskLevel" placeholder="请选择">
            <el-option label="全部等级" :value="undefined" />
            <el-option label="低风险" value="low" />
            <el-option label="中风险" value="medium" />
            <el-option label="高风险" value="high" />
            <el-option label="重大风险" value="critical" />
          </el-select>
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSearch">查询</el-button>
          <el-button v-if="!isProjectInfo" @click="handleResetForm('searchFormRef')">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>
    <!-- toolbar-wrapper 模块 -->
    <el-card shadow="never" class="toolbar-wrapper">
      <div>
        <el-button type="danger" @click="handleBatchDelete">批量删除</el-button>
        <el-button type="primary" @click="importTaskDialogVisible = true">导入工单</el-button>
        <el-button type="primary" @click="exportTask">导出工单</el-button>
      </div>
      <el-button type="primary" @click="createTaskDialogVisible = true">新建运维工单</el-button>
    </el-card>
    <el-card shadow="never">
      <!-- table-wrapper 模块 -->
      <el-table
        class="table-wrapper"
        :data="tableData"
        @row-dblclick="handleRowClick"
        highlight-current-row
        :row-style="{ cursor: 'pointer' }"
        @selection-change="handleSelectionChange"
      >
        <el-table-column type="selection" width="55"> </el-table-column>
        <el-table-column label="工单编号" prop="workOrderNo" align="center" min-width="190" show-overflow-tooltip />
        <el-table-column label="工单名称" prop="taskName" align="center" />
        <el-table-column label="类型" align="center" width="95">
          <template slot-scope="scope">{{ workOrderTypeLabel(scope.row.workOrderType) }}</template>
        </el-table-column>
        <el-table-column label="风险" align="center" width="90">
          <template slot-scope="scope">
            <el-tag :type="riskTagType(scope.row.riskLevel)" size="small">{{ riskLevelLabel(scope.row.riskLevel) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="所属应用" prop="projectName" align="center" />
        <el-table-column label="运行环境" prop="stageName" align="center" />
        <el-table-column label="执行人" prop="executor" align="center" />
        <el-table-column label="工单状态" align="center">
          <template slot-scope="scope">
            <el-tag :type="opsStatusTagType(scope.row.opsStatus)">{{ scope.row.opsStatusName }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="优先级" align="center" width="150">
          <template slot-scope="scope">
            <div v-if="scope.row.taskPriorityName === '最高'">
              <span>最高</span>
              <el-rate :value="5" :colors="rateColors" disabled />
            </div>
            <div v-else-if="scope.row.taskPriorityName === '较高'">
              <span>较高</span>
              <el-rate :value="4" :colors="rateColors" disabled />
            </div>
            <div v-else-if="scope.row.taskPriorityName === '普通'">
              <span>普通</span>
              <el-rate :value="3" :colors="rateColors" disabled />
            </div>
            <div v-else-if="scope.row.taskPriorityName === '较低'">
              <span>较低</span>
              <el-rate :value="2" :colors="rateColors" disabled />
            </div>
            <div v-else-if="scope.row.taskPriorityName === '最低'">
              <span>最低</span>
              <el-rate :value="1" :colors="rateColors" disabled />
            </div>
            <span v-else>{{ scope.row.taskPriorityName }}</span>
          </template>
        </el-table-column>
        <!-- <el-table-column label="当前审批" prop="" align="center" /> -->
        <el-table-column label="创建人" prop="createdBy" align="center" />
        <el-table-column label="处理周期(天)" prop="period" align="center" width="110" />
        <el-table-column label="截止时间" prop="closeTime" align="center" />
        <el-table-column label="处理进度" align="center">
          <template slot-scope="scope">
            <el-progress :percentage="scope.row.taskProcess"></el-progress>
          </template>
        </el-table-column>
        <el-table-column label="操作" align="center" width="150">
          <template slot-scope="scope">
            <el-button type="text" @click="handleInfo(scope.row)">详情</el-button>
            <el-button type="text" @click="handleDelete(scope.row)" style="color: #f56c6c">删除</el-button>
            <el-dropdown @command="(command) => handleCommand(command, scope.row)">
              <el-button type="text" icon="el-icon-d-arrow-right">更多</el-button>
              <el-dropdown-menu slot="dropdown">
                <el-dropdown-item v-if="scope.row.opsStatus === 'DRAFT'" command="approval">发起审批</el-dropdown-item>
                <el-dropdown-item v-if="scope.row.workFlowable && scope.row.workFlowable.procInsId" command="approvalProgress">审批进度</el-dropdown-item>
                <el-dropdown-item v-if="scope.row.opsStatus === 'DRAFT'" command="setTask">工单设置</el-dropdown-item>
              </el-dropdown-menu>
            </el-dropdown>
          </template>
        </el-table-column>
      </el-table>
      <!-- pager-wrapper 模块 -->
      <div class="pager-wrapper">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next, jumper"
          :page-sizes="[10, 20, 50]"
          :total="total"
          :page-size="pageSize"
          :current-page="currentPage"
          @size-change="handleSizeChange"
          @current-change="handleCurrentChange"
        >
        </el-pagination>
      </div>
    </el-card>
    <!-- 新建任务对话框 -->
    <CreateTaskDialog
      :visible.sync="createTaskDialogVisible"
      :getTableData="getTableData"
      :projectOptions="projectOptions"
      :taskPriorityOptions="taskPriorityOptions"
      :isProjectInfo="isProjectInfo"
      :projectId="projectData && projectData.projectId"
    />
    <!-- 导入任务对话框 -->
    <el-dialog title="导入运维工单" :visible.sync="importTaskDialogVisible" width="50%">
      <h3>第一步：下载模板并填写</h3>
      <p>请先下载「运维工单模板」并按照模板填写后再上传。</p>
      <el-button @click="downloadTaskTemplate">下载模板</el-button>
      <h3>第二步：上传填写好的文件</h3>
      <el-upload
        :action="uploadFileUrl"
        :headers="uploadFileHeaders"
        :data="uploadFileData"
        :show-file-list="false"
        :auto-upload="true"
        :before-upload="handleBeforeUpload"
        :on-success="handleUploadSuccess"
        :on-error="handleUploadError"
      >
        <el-button type="primary">上传文件</el-button>
      </el-upload>
    </el-dialog>
    <!-- 任务设置对话框 -->
    <SetTaskDialog
      :visible.sync="setTaskDialogVisible"
      :taskId="setTaskId"
      :workFlowable="workFlowable"
      :getTableData="getTableData"
    />
    <!-- 发起审批对话框 -->
    <Start
      :visible.sync="startDialogVisible"
      :taskId="setTaskId"
      :workFlowable="workFlowable"
      :info="info"
      @success="getTableData"
    />
  </div>
</template>

<script>
import { projectStatus } from "@/utils/projectUtils.js"
import CreateTaskDialog from "./components/CreateTaskDialog.vue"
import SetTaskDialog from "./components/SetTaskDialog.vue"
import Start from "./components/Start.vue"
import { getTaskListApi, deleteTaskApi } from "@/api/pmhub-project/my-task.js"
import { getProjectListApi } from "@/api/dashboard/index.js"
import { getStageListApi, getProjectTaskListApi } from "@/api/pmhub-project/my-project.js"
import { getApprovalSetApi } from "@/api/public/public.js"
import { getToken } from "@/utils/auth"

export default {
  name: "MyTask",
  components: { CreateTaskDialog, SetTaskDialog, Start },
  props: {
    // 菜单入口对应的预设筛选：all、todo、created、finished。
    menuView: {
      type: String,
      default: 'all'
    },
    // 是否是从项目详情进入到该页面
    isProjectInfo: {
      type: Boolean,
      default: false,
    },
    // 项目基本数据（从项目详情进入时有用）
    projectData: {
      type: Object,
      default: null,
    },
  },
  data() {
    return {
      loading: false,

      /* search-wrapper 模块 */
      searchData: {
        workOrderNo: "",
        taskName: "",
        workOrderType: undefined,
        riskLevel: undefined,
        projectId: undefined,
        stageCode: undefined,
        executor: "",
        createdBy: "",
        executeStatus: undefined,
        opsStatus: undefined,
        status: undefined,
        taskPriority: undefined,
      },
      // 所属项目需要的下拉框数据
      projectOptions: [],
      // 所属阶段需要的下拉框数据
      stageCodeOptions: [],
      // 执行状态需要的下拉框数据
      executeStatusOptions: [
        {
          label: "全部状态",
          value: undefined,
        },
        {
          label: "未开始",
          value: 0,
        },
        {
          label: "进行中",
          value: 1,
        },
        {
          label: "已完成",
          value: 2,
        },
      ],
      // 任务状态需要的下拉框数据
      statusOptions: [
        {
          label: "全部状态",
          value: undefined,
        },
        {
          label: "未开始",
          value: 0,
        },
        {
          label: "进行中",
          value: 1,
        },
        {
          label: "已完成",
          value: 2,
        },
        {
          label: "已逾期",
          value: 3,
        },
      ],
      // 优先级需要的下拉框数据
      taskPriorityOptions: [
        {
          label: "最高",
          value: 0,
        },
        {
          label: "较高",
          value: 1,
        },
        {
          label: "普通",
          value: 2,
        },
        {
          label: "较低",
          value: 3,
        },
        {
          label: "最低",
          value: 4,
        },
      ],

      /* toolbar-wrapper 模块 */

      /* table-wrapper 模块 */
      multipleSelection: [],
      tableData: [],
      rateColors: ["#909399", "#E6A23C", "#F56C6C"],

      /* pager-wrapper 模块 */
      total: 0,
      currentPage: 1,
      pageSize: 10,

      /* 新建任务对话框 */
      createTaskDialogVisible: false,

      /* 导入任务对话框 */
      importTaskDialogVisible: false,
      uploadFileUrl: process.env.VUE_APP_BASE_API + "/project/task/import",
      uploadFileHeaders: { Authorization: "Bearer " + getToken() },
      uploadFileData: {},

      /** 任务设置对话框 */
      setTaskDialogVisible: false,
      setTaskId: "",
      workFlowable: {},

      /** 发起审批对话框 */
      startDialogVisible: false,
      info: {},
    }
  },
  methods: {
    opsStatusTagType(status) {
      if (status === "CLOSED" || status === "ROLLED_BACK") return "success"
      if (status === "APPROVING" || status === "EXECUTING") return "primary"
      if (status === "ROLLBACK_REQUIRED") return "danger"
      if (status === "PENDING_VERIFY") return "warning"
      return "info"
    },
    applyMenuViewFilter() {
      const currentNickName = this.$store.getters.nickName
      if (this.menuView === 'todo') {
        this.searchData.executor = currentNickName
      } else if (this.menuView === 'created') {
        this.searchData.createdBy = currentNickName
      } else if (this.menuView === 'finished') {
        this.searchData.opsStatus = 'CLOSED'
      }
    },
    /* search-wrapper 模块 */
    handleSearch() {
      this.currentPage = 1
      this.getTableData()
    },
    handleResetForm(ref) {
      this.$refs[ref].resetFields()
      this.getTableData()
    },
    changeSearchProject(projectId) {
      this.stageCodeOptions = [{ stageName: "全部环境", stageCode: undefined }]
      getStageListApi(projectId).then((res) => {
        // 查询阶段列表
        this.stageCodeOptions = [{ stageName: "全部环境", stageCode: undefined }, ...res.data]
      })
    },

    /* toolbar-wrapper 模块 */
    handleBatchDelete() {
      if (this.multipleSelection.length === 0) return
      const data = {
        taskIdList: [],
      }
      for (let i = 0; i < this.multipleSelection.length; i++) {
        data.taskIdList.push(this.multipleSelection[i].taskId)
      }
      this.$modal
        .confirm(`是否确认删除所选工单？`)
        .then(() => {
          return deleteTaskApi(data)
        })
        .then(() => {
          this.$modal.msgSuccess("批量删除成功")
          this.getTableData()
          this.multipleSelection = []
        })
        .catch(() => {})
    },
    exportTask() {
      if (this.multipleSelection.length === 0) {
        this.download("/project/task/exportAll", {}, "所有运维工单.xlsx")
        return
      }
      const data = {
        taskIds: "",
      }
      for (let i = 0; i < this.multipleSelection.length; i++) {
        data.taskIds += this.multipleSelection[i].taskId + ","
      }
      this.download("/project/task/export", data, "运维工单.xlsx")
    },

    /* table-wrapper 模块 */
    getTableData() {
      this.loading = true
      const api = this.isProjectInfo ? getProjectTaskListApi : getTaskListApi
      api({
        pageNum: this.currentPage,
        pageSize: this.pageSize,
        taskName: this.searchData.taskName,
        workOrderNo: this.searchData.workOrderNo,
        workOrderType: this.searchData.workOrderType,
        riskLevel: this.searchData.riskLevel,
        projectId: this.searchData.projectId,
        stageCode: this.searchData.stageCode,
        executor: this.searchData.executor,
        createdBy: this.searchData.createdBy,
        executeStatus: this.searchData.executeStatus,
        opsStatus: this.searchData.opsStatus,
        status: this.searchData.status,
        taskPriority: this.searchData.taskPriority,
      })
        .then((res) => {
          this.total = res.data.total
          this.tableData = res.data.list
        })
        .catch(() => {
          this.tableData = []
        })
        .finally(() => {
          this.loading = false
        })
    },
    handleRowClick(row, column) {
      this.handleInfo(row)
    },
    workOrderTypeLabel(value) {
      return { release: "发布", change: "变更", inspection: "巡检", incident: "故障" }[value] || value || "-"
    },
    riskLevelLabel(value) {
      return { low: "低", medium: "中", high: "高", critical: "重大" }[value] || value || "-"
    },
    riskTagType(value) {
      return { low: "success", medium: "warning", high: "danger", critical: "danger" }[value] || "info"
    },
    handleSelectionChange(val) {
      this.multipleSelection = val
    },
    handleInfo(row) {
      this.$router.push({ path: "/pmhub-project/my-task/info", query: { taskId: row.taskId } })
    },
    handleDelete(row) {
      const data = {
        taskIdList: [row.taskId],
      }
      this.$modal
        .confirm(`是否确认删除该工单：${row.taskName}？`)
        .then(() => {
          return deleteTaskApi(data)
        })
        .then(() => {
          this.$modal.msgSuccess("删除成功")
          this.getTableData()
        })
        .catch(() => {})
    },
    // 更多
    handleCommand(command, row) {
      switch (command) {
        case "approval":
          this.handleApproved(row)
          break
        case "approvalProgress":
          this.handleApprovalProgress(row)
          break
        case "setTask":
          this.handleSetTask(row)
          break
        default:
          break
      }
    },
    async handleApproved(row) {
      if (row.opsStatus !== "DRAFT") {
        this.$modal.msgWarning("只有草稿状态的工单可以发起审批")
        return
      }
      // 修改说明：之前是在列表中获取 workFlowable 相关数据以得到拿到对应审批表单所需的参数，现在修改为调用一个接口获取对应参数
      await this.getApprovalSet(row.taskId)
      const approved = this.workFlowable?.approved
      if (approved === undefined || approved === "1") {
        this.$modal.msgWarning("请先在工单设置中绑定变更审批流程")
        return
      }
      this.setTaskId = row.taskId
      this.info = row
      this.startDialogVisible = true
    },
    handleApprovalProgress(row) {
      const approved = row.workFlowable?.approved
      const procInsId = row.workFlowable?.procInsId
      if (approved === undefined || approved === "1" || procInsId === undefined || procInsId === "") {
        this.$modal.msgWarning("请先发起一个审批流程")
        return
      }
      this.$router.push({
        path: "/workflow/process/detail/" + row.workFlowable?.procInsId,
        query: {
          definitionId: row.workFlowable?.definitionId,
          deployId: row.workFlowable?.deploymentId,
          taskId: row.workFlowable?.taskId,
          finished: false,
        },
      })
    },
    async handleSetTask(row) {
      await this.getApprovalSet(row.taskId)
      this.setTaskId = row.taskId
      this.setTaskDialogVisible = true
    },
    async getApprovalSet(taskId) {
      // 查询审批设置数据
      const res = await getApprovalSetApi("task", { taskId })
      this.workFlowable = res.data
    },

    /* pager-wrapper 模块 */
    handleCurrentChange(value) {
      this.currentPage = value
      this.getTableData()
    },
    handleSizeChange(value) {
      this.pageSize = value
      this.getTableData()
    },

    /* 新建任务对话框 */

    /* 导入任务对话框 */
    downloadTaskTemplate() {
      this.download("/project/task/downloadTaskTemplate", {}, "运维工单模板.xlsx")
    },
    handleBeforeUpload(file) {
      // 上传文件之前触发
      this.loading = true
      const isXlsx = file.type === "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
      // const isLt50M = file.size / 1024 / 1024 < 50
      // if (!isLt50M) {
      //   this.$message.error("上传文件大小不能超过 50MB!")
      // }
      if (!isXlsx) {
        this.$message.error("只能是 xlsx 格式文件!")
        this.loading = false
      }
      return isXlsx
    },
    handleUploadError() {
      // 上传失败时触发
      this.loading = false
      this.$modal.msgError("上传文件失败")
    },
    handleUploadSuccess(res) {
      // 上传成功时触发
      this.loading = false
      if (res.code === 200) {
        this.$modal.msgSuccess("上传文件成功")
        this.importTaskDialogVisible = false
        this.getTableData()
      } else {
        this.$modal.msgError(res.msg || "上传文件异常")
      }
    },
  },
  mounted() {
    this.applyMenuViewFilter()
    getProjectListApi().then((res) => {
      // 获取项目列表
      this.projectOptions = res.data
      //处理已暂停的项目状态
      projectStatus(this.projectOptions)
      // 如果是从项目详情进入该页面，那么需要将项目ID的值固定
      if (this.isProjectInfo) {
        this.searchData.projectId = this.projectData.projectId
        this.changeSearchProject(this.searchData.projectId)
      }
      this.getTableData()
    })
  },
  beforeDestroy() {},
}
</script>

<style scoped lang="scss">
.search-wrapper {
  margin-bottom: 20px;
  ::v-deep .el-card__body {
    padding-bottom: 2px;
  }
}

.toolbar-wrapper {
  margin-bottom: 20px;
  ::v-deep .el-card__body {
    display: flex;
    justify-content: space-between;
  }
}

.table-wrapper {
  margin-bottom: 20px;
}

.pager-wrapper {
  display: flex;
  justify-content: flex-end;
}
</style>
