<template>
  <div>
    <el-dialog
      :title="isSubTask ? '新增执行步骤' : '新建运维工单'"
      :visible.sync="visible"
      width="50%"
      :before-close="handleClose"
      @open="handleOpen"
    >
      <el-form ref="formRef" :rules="rules" :model="formData" label-width="150px" label-position="top" inline>
        <el-form-item prop="taskName" :label="isSubTask ? '步骤名称' : '工单名称'">
          <el-input v-model="formData.taskName" :placeholder="isSubTask ? '请输入执行步骤名称' : '请输入工单名称'" />
        </el-form-item>
        <el-form-item v-if="!isSubTask" prop="workOrderType" label="工单类型">
          <el-select v-model="formData.workOrderType" placeholder="请选择工单类型">
            <el-option
              v-for="item in workOrderTypeOptions"
              :key="item.value"
              :label="item.label"
              :value="item.value"
            />
          </el-select>
        </el-form-item>
        <el-form-item v-if="!isSubTask" prop="riskLevel" label="风险等级">
          <el-select v-model="formData.riskLevel" placeholder="请选择风险等级">
            <el-option label="低风险" value="low" />
            <el-option label="中风险" value="medium" />
            <el-option label="高风险" value="high" />
            <el-option label="重大风险" value="critical" />
          </el-select>
        </el-form-item>
        <el-form-item prop="approvalName">
          <template slot="label">
            <span>变更审批</span>
            <el-button type="text" style="margin-left: 10px" @click="setTaskDialogVisible = true">选择流程</el-button>
          </template>
          <el-input v-model="formData.approvalName" disabled />
        </el-form-item>
        <el-form-item prop="projectId" label="所属应用">
          <el-select
            v-model="formData.projectId"
            placeholder="请选择"
            @change="changeDialogProject"
            :disabled="isSubTask || isProjectInfo"
            filterable
          >
            <el-option
              v-for="(item, index) in projectOptions"
              :key="index"
              :label="item.projectName"
              :value="item.projectId"
              :disabled="item.disabled"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="taskPriority" label="优先级">
          <el-select v-model="formData.taskPriority" placeholder="请选择">
            <el-option
              v-for="(item, index) in taskPriorityOptions"
              :key="index"
              :label="item.label"
              :value="item.value"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="userId" label="执行人">
          <el-select v-model="formData.userId" placeholder="请选择" filterable>
            <el-option v-for="(item, index) in userOptions" :key="index" :label="item.nickName" :value="item.userId">
            </el-option>
          </el-select>
        </el-form-item>
        <el-form-item prop="projectStageId" label="运行环境">
          <el-select v-model="formData.projectStageId" placeholder="请选择">
            <el-option
              v-for="(item, index) in dialogStageOptions"
              :key="index"
              :label="item.stageName"
              :value="item.stageId"
            >
            </el-option>
          </el-select>
        </el-form-item>
        <el-row>
          <el-col :span="24">
            <el-form-item prop="description" :label="isSubTask ? '步骤说明' : '执行方案与回滚方案'">
              <div v-if="!isSubTask" class="template-action">
                <el-button type="text" icon="el-icon-document-copy" @click="applyWorkOrderTemplate">
                  填入{{ selectedWorkOrderTypeLabel }}模板
                </el-button>
              </div>
              <editor v-model="formData.description" :min-height="192" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-row v-if="!isSubTask">
          <el-col :span="24">
            <el-form-item prop="impactScope" label="影响范围">
              <el-input v-model="formData.impactScope" type="textarea" :rows="2" placeholder="说明受影响的应用、用户、数据或服务范围" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item prop="verificationPlan" label="验证方案">
              <el-input v-model="formData.verificationPlan" type="textarea" :rows="3" placeholder="说明执行完成后的业务和技术验证步骤" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item prop="rollbackPlan" label="回滚方案">
              <el-input v-model="formData.rollbackPlan" type="textarea" :rows="3" placeholder="说明回滚条件、步骤、负责人和预计耗时" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item prop="taskFlow" label="处理流程">
          <el-input v-model="formData.taskFlow" placeholder="请输入处理流程名称" />
        </el-form-item>
        <el-form-item prop="plannedStartTime" label="计划开始时间">
          <el-date-picker
            v-model="formData.plannedStartTime"
            type="datetime"
            value-format="yyyy-MM-dd HH:mm:ss"
            placeholder="选择日期时间"
          >
          </el-date-picker>
        </el-form-item>
        <el-form-item prop="plannedEndTime" label="计划结束时间">
          <el-date-picker
            v-model="formData.plannedEndTime"
            type="datetime"
            value-format="yyyy-MM-dd HH:mm:ss"
            placeholder="选择日期时间"
          >
          </el-date-picker>
        </el-form-item>
        <el-form-item prop="closeTime" label="截止时间">
          <el-date-picker
            v-model="formData.closeTime"
            type="datetime"
            value-format="yyyy-MM-dd HH:mm:ss"
            placeholder="选择日期时间"
          >
          </el-date-picker>
        </el-form-item>
      </el-form>
      <template slot="footer">
        <el-button @click="handleClose">取 消</el-button>
        <el-button type="primary" @click="handleCreate">确 定</el-button>
      </template>
    </el-dialog>
    <!-- 任务设置对话框 -->
    <SetTaskDialog :visible.sync="setTaskDialogVisible" @change="changeApproval" v-if="visible" />
  </div>
</template>

<script>
import { createTaskApi, getTaskExecutorListApi, createSubTaskApi } from "@/api/pmhub-project/my-task.js"
import { getStageListApi } from "@/api/pmhub-project/my-project.js"
import SetTaskDialog from "./SetTaskDialog.vue"

export default {
  name: "CreateTaskDialog",
  components: { SetTaskDialog },
  dicts: ['ops_work_order_type'],
  props: {
    visible: {
      type: Boolean,
      default: false,
    },
    // 重新获取表格数据
    getTableData: {
      type: Function,
      required: true,
    },
    // 所属项目需要的下拉框数据
    projectOptions: {
      type: Array,
      required: true,
    },
    // 优先级需要的下拉框数据
    taskPriorityOptions: {
      type: Array,
      required: true,
    },
    // 是否为添加子任务（一共有添加任务和添加子任务两种模式）
    isSubTask: {
      type: Boolean,
      default: false,
    },
    // 父任务 ID（添加子任务时需要传递）
    taskId: {
      type: String,
      default: "",
    },
    // 是否是从项目详情进入到该页面
    isProjectInfo: {
      type: Boolean,
      default: false,
    },
    // 项目 ID（"添加子任务" 和从 "从项目详情进入到该页面" 时需要传递）
    projectId: {
      type: String,
      default: "",
    },
  },

  data() {
    return {
      formData: {
        taskName: "",
        workOrderType: "change",
        riskLevel: "medium",
        impactScope: "",
        verificationPlan: "",
        rollbackPlan: "",
        projectId: "",
        taskPriority: "",
        userId: "",
        projectStageId: "",
        description: "",
        taskFlow: "",
        plannedStartTime: "",
        plannedEndTime: "",
        closeTime: "",
        // 审批设置相关
        approvalName: "当前审批流：无需审批", // 当前选择的流程名
        approved: "1", // 1:无需审批 0:需要审批
        definitionId: "", // 当前选择的流程 id
        deploymentId: "", // 当前选择的部署 id
      },
      workOrderTypeFallback: [
        {
          label: "发布工单",
          value: "release",
          template: ["工单类型：发布工单", "发布版本：", "发布环境：", "变更内容：", "影响范围：", "执行步骤：", "验证方法：", "回滚方案："],
        },
        {
          label: "变更工单",
          value: "change",
          template: ["工单类型：变更工单", "变更对象：", "变更原因：", "影响范围：", "风险说明：", "执行步骤：", "验证方法：", "回滚方案："],
        },
        {
          label: "巡检工单",
          value: "inspection",
          template: ["工单类型：巡检工单", "巡检范围：", "检查项目：", "异常情况：", "处理建议：", "巡检结论："],
        },
        {
          label: "故障工单",
          value: "incident",
          template: ["工单类型：故障工单", "故障现象：", "影响范围：", "发现时间：", "恢复时间：", "处理过程：", "根本原因：", "后续措施："],
        },
      ],
      userOptions: [], // 执行人需要的下拉框数据
      dialogStageOptions: [], // 所属阶段需要的下拉框数据
      rules: {
        taskName: [{ required: true, message: "必填", trigger: "blur" }],
        workOrderType: [{ required: true, message: "必填", trigger: "change" }],
        riskLevel: [{ required: true, message: "必填", trigger: "change" }],
        approvalName: [{ required: true, message: "必填", trigger: "blur" }],
        projectId: [{ required: true, message: "必填", trigger: "change" }],
        taskPriority: [{ required: true, message: "必填", trigger: "change" }],
        userId: [{ required: true, message: "必填", trigger: "change" }],
      },
      /** 任务设置对话框 */
      setTaskDialogVisible: false,
    }
  },
  computed: {
    workOrderTypeOptions() {
      const dictionary = this.dict && this.dict.type ? this.dict.type.ops_work_order_type : []
      if (!dictionary || dictionary.length === 0) {
        return this.workOrderTypeFallback
      }
      return dictionary.map((item) => {
        const fallback = this.workOrderTypeFallback.find((option) => option.value === item.value)
        return {
          label: item.label,
          value: item.value,
          template: fallback ? fallback.template : []
        }
      })
    },
    selectedWorkOrderTypeLabel() {
      return this.workOrderTypeOptions.find((item) => item.value === this.formData.workOrderType)?.label || "工单"
    },
  },
  methods: {
    handleCreate() {
      this.$refs["formRef"].validate((valid) => {
        if (valid) {
          if (this.isSubTask) {
            createSubTaskApi({
              taskId: this.taskId,
              taskName: this.formData.taskName,
              projectId: this.formData.projectId,
              taskPriority: this.formData.taskPriority,
              userId: this.formData.userId,
              projectStageId: this.formData.projectStageId,
              description: this.formData.description,
              taskFlow: this.formData.taskFlow,
              beginTime: this.formData.plannedStartTime ? this.formData.plannedStartTime : undefined,
              endTime: this.formData.plannedEndTime ? this.formData.plannedEndTime : undefined,
              closeTime: this.formData.closeTime ? this.formData.closeTime : undefined,
              approved: this.formData.approved,
              definitionId: this.formData.definitionId,
              deploymentId: this.formData.deploymentId,
            }).then((res) => {
              this.$modal.msgSuccess("创建执行步骤成功")
              this.getTableData()
            })
          } else {
            createTaskApi({
              taskName: this.formData.taskName,
              workOrderType: this.formData.workOrderType,
              riskLevel: this.formData.riskLevel,
              impactScope: this.formData.impactScope,
              verificationPlan: this.formData.verificationPlan,
              rollbackPlan: this.formData.rollbackPlan,
              projectId: this.formData.projectId,
              taskPriority: this.formData.taskPriority,
              userId: this.formData.userId,
              projectStageId: this.formData.projectStageId,
              description: this.formData.description,
              taskFlow: this.formData.taskFlow,
              plannedStartTime: this.formData.plannedStartTime ? this.formData.plannedStartTime : undefined,
              plannedEndTime: this.formData.plannedEndTime ? this.formData.plannedEndTime : undefined,
              beginTime: this.formData.plannedStartTime ? this.formData.plannedStartTime : undefined,
              endTime: this.formData.plannedEndTime ? this.formData.plannedEndTime : undefined,
              closeTime: this.formData.closeTime ? this.formData.closeTime : undefined,
              approved: this.formData.approved,
              definitionId: this.formData.definitionId,
              deploymentId: this.formData.deploymentId,
            }).then((res) => {
              this.$modal.msgSuccess("创建运维工单成功")
              this.getTableData()
              this.handleClose()
            })
          }
        } else {
          return false
        }
      })
    },
    handleClose() {
      this.$refs["formRef"].resetFields()
      this.userOptions = []
      this.dialogStageOptions = []
      this.resetApproval()
      this.$emit("update:visible", false)
    },
    handleOpen() {
      if (this.isSubTask || this.isProjectInfo) {
        this.formData.projectId = this.projectId
        this.changeDialogProject(this.projectId)
      }
      if (!this.isSubTask && !this.formData.description) {
        this.applyWorkOrderTemplate()
      }
    },
    applyWorkOrderTemplate() {
      const selected = this.workOrderTypeOptions.find((item) => item.value === this.formData.workOrderType)
      if (!selected) return
      this.formData.description = selected.template
        .map((line, index) => `<p>${index === 0 ? `<strong>${line}</strong>` : line}</p>`)
        .join("")
    },
    changeDialogProject(projectId) {
      this.formData.userId = ""
      this.formData.projectStageId = ""
      this.userOptions = []
      this.dialogStageOptions = []
      getTaskExecutorListApi(projectId).then((res) => {
        // 查询执行人列表
        this.userOptions = res.data
      })
      getStageListApi(projectId).then((res) => {
        // 查询阶段列表
        this.dialogStageOptions = res.data
      })
    },

    /** 任务设置对话框 */
    changeApproval(data) {
      this.formData.approvalName = "当前审批流：" + (data.isApproval ? data.taskApprovalName : "无需审批")
      this.formData.approved = data.isApproval ? "0" : "1"
      this.formData.definitionId = data.isApproval ? data.taskDefinitionId : ""
      this.formData.deploymentId = data.isApproval ? data.taskDeploymentId : ""
      this.setTaskDialogVisible = false
    },
    // 重置审批设置数据
    resetApproval() {
      this.formData.approvalName = "当前审批流：无需审批"
      this.formData.approved = "1"
      this.formData.definitionId = ""
      this.formData.deploymentId = ""
    },
  },
  mounted() {},
}
</script>

<style scoped lang="scss">
.template-action {
  margin-bottom: 8px;
}
</style>
