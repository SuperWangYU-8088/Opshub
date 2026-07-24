package com.laigeoffer.pmhub.project.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.laigeoffer.pmhub.common.constant.HttpStatus;
import com.laigeoffer.pmhub.common.core.domain.entity.SysRole;
import com.laigeoffer.pmhub.common.enums.OpsWorkOrderStatusEnum;
import com.laigeoffer.pmhub.common.exception.ServiceException;
import com.laigeoffer.pmhub.common.utils.SecurityUtils;
import com.laigeoffer.pmhub.project.domain.Project;
import com.laigeoffer.pmhub.project.domain.ProjectFile;
import com.laigeoffer.pmhub.project.domain.ProjectMember;
import com.laigeoffer.pmhub.project.domain.ProjectStage;
import com.laigeoffer.pmhub.project.domain.ProjectTask;
import com.laigeoffer.pmhub.project.mapper.ProjectFileMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectMemberMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectStageMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectTaskMapper;
import org.springframework.stereotype.Service;

import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;

/**
 * Enforces object-level access for applications, work orders and attachments.
 */
@Service
public class ApplicationAccessService {

    private static final String PROJECT_TYPE = "project";
    private static final String TASK_TYPE = "task";
    private static final String TEMPLATE_TYPE = "template";
    private static final String ROLE_OPS_LEAD = "ops_lead";
    private static final String ROLE_APP_OWNER = "app_owner";

    private final ProjectMapper projectMapper;
    private final ProjectTaskMapper projectTaskMapper;
    private final ProjectFileMapper projectFileMapper;
    private final ProjectMemberMapper projectMemberMapper;
    private final ProjectStageMapper projectStageMapper;

    public ApplicationAccessService(ProjectMapper projectMapper,
                                    ProjectTaskMapper projectTaskMapper,
                                    ProjectFileMapper projectFileMapper,
                                    ProjectMemberMapper projectMemberMapper,
                                    ProjectStageMapper projectStageMapper) {
        this.projectMapper = projectMapper;
        this.projectTaskMapper = projectTaskMapper;
        this.projectFileMapper = projectFileMapper;
        this.projectMemberMapper = projectMemberMapper;
        this.projectStageMapper = projectStageMapper;
    }

    public Project requireProjectRead(String projectId) {
        Project project = requireProject(projectId);
        if (canAccessAll() || isProjectMember(projectId, currentUserId())) {
            return project;
        }
        throw forbidden();
    }

    public Project requireProjectManage(String projectId) {
        Project project = requireProject(projectId);
        Long userId = currentUserId();
        if (canAccessAll()
                || (hasRole(ROLE_APP_OWNER) && isProjectMember(projectId, userId))
                || Objects.equals(project.getUserId(), userId)) {
            return project;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskRead(String taskId) {
        ProjectTask task = requireTask(taskId);
        Long userId = currentUserId();
        if (canAccessAll()
                || (hasRole(ROLE_APP_OWNER) && isProjectMember(task.getProjectId(), userId))
                || isTaskMember(taskId, userId)
                || Objects.equals(task.getCreatedBy(), SecurityUtils.getUsername())) {
            return task;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskManage(String taskId) {
        return requireTaskEdit(taskId);
    }

    public ProjectTask requireTaskEdit(String taskId) {
        ProjectTask task = requireTask(taskId);
        Project project = requireProject(task.getProjectId());
        Long userId = currentUserId();
        if (canAccessAll()
                || Objects.equals(project.getUserId(), userId)
                || (hasRole(ROLE_APP_OWNER) && isProjectMember(task.getProjectId(), userId))
                || Objects.equals(task.getCreatedBy(), SecurityUtils.getUsername())) {
            return task;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskExecute(String taskId) {
        ProjectTask task = requireTask(taskId);
        if (canAccessAll()
                || Objects.equals(task.getUserId(), currentUserId())
                || (task.getUserId() == null && Objects.equals(task.getCreatedBy(), SecurityUtils.getUsername()))) {
            return task;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskTransition(String taskId, String targetStatus) {
        ProjectTask task = requireTask(taskId);
        OpsWorkOrderStatusEnum target = OpsWorkOrderStatusEnum.fromStatus(targetStatus);
        if (target == null) {
            throw new ServiceException("工单目标状态不合法", HttpStatus.BAD_REQUEST);
        }
        if (target == OpsWorkOrderStatusEnum.CLOSED
                || (target == OpsWorkOrderStatusEnum.ROLLBACK_REQUIRED
                && OpsWorkOrderStatusEnum.PENDING_VERIFY.getStatus().equals(task.getOpsStatus()))) {
            return requireTaskVerify(taskId);
        }
        return requireTaskExecute(taskId);
    }

    public ProjectTask requireTaskDelete(String taskId) {
        ProjectTask task = requireTask(taskId);
        Long userId = currentUserId();
        if (canAccessAll() || (hasRole(ROLE_APP_OWNER) && isProjectMember(task.getProjectId(), userId))) {
            return task;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskApproval(String taskId) {
        ProjectTask task = requireTask(taskId);
        Long userId = currentUserId();
        if (canAccessAll()
                || (hasRole(ROLE_APP_OWNER) && isProjectMember(task.getProjectId(), userId))
                || Objects.equals(task.getCreatedBy(), SecurityUtils.getUsername())) {
            return task;
        }
        throw forbidden();
    }

    public ProjectTask requireTaskVerify(String taskId) {
        ProjectTask task = requireTask(taskId);
        Project project = requireProject(task.getProjectId());
        Long userId = currentUserId();
        if (canAccessAll()
                || Objects.equals(project.getUserId(), userId)
                || (hasRole(ROLE_APP_OWNER) && isProjectMember(task.getProjectId(), userId))) {
            return task;
        }
        throw forbidden();
    }

    public void enrichTaskApprovalVariables(String taskId, Map<String, Object> variables) {
        ProjectTask task = requireTaskApproval(taskId);
        Project project = requireProject(task.getProjectId());
        if (project.getUserId() == null) {
            throw new ServiceException("应用未配置负责人，不能发起审批", HttpStatus.BAD_REQUEST);
        }
        variables.put("appOwnerId", String.valueOf(project.getUserId()));
        variables.put("workOrderId", taskId);
        variables.put("applicationId", task.getProjectId());
    }

    public void requireTaskCreate(String projectId) {
        requireProjectRead(projectId);
    }

    public void requireTaskChildCreate(String parentTaskId, String projectId) {
        ProjectTask parent = requireTaskEdit(parentTaskId);
        if (!Objects.equals(parent.getProjectId(), projectId)) {
            throw new ServiceException("执行步骤必须属于父工单所在应用", HttpStatus.BAD_REQUEST);
        }
    }

    public void requireTaskRead(Collection<String> taskIds) {
        safeCollection(taskIds).forEach(this::requireTaskRead);
    }

    public void requireTaskDelete(Collection<String> taskIds) {
        safeCollection(taskIds).forEach(this::requireTaskDelete);
    }

    public void requireFileList(String type, String ownerId) {
        if (TASK_TYPE.equals(type) || TEMPLATE_TYPE.equals(type)) {
            requireTaskRead(ownerId);
        } else {
            requireProjectRead(ownerId);
        }
    }

    public void requireFileUpload(String type, String ownerId) {
        if (TASK_TYPE.equals(type) || TEMPLATE_TYPE.equals(type)) {
            requireTaskManage(ownerId);
        } else if (PROJECT_TYPE.equals(type)) {
            requireProjectRead(ownerId);
        } else {
            throw new ServiceException("不支持的附件类型", HttpStatus.BAD_REQUEST);
        }
    }

    public ProjectFile requireFileRead(String fileId) {
        ProjectFile file = requireFile(fileId);
        if (TASK_TYPE.equals(file.getType()) || TEMPLATE_TYPE.equals(file.getType())) {
            requireTaskRead(file.getPtId());
        } else {
            requireProjectRead(file.getProjectId() == null ? file.getPtId() : file.getProjectId());
        }
        return file;
    }

    public ProjectFile requireFileManage(String fileId) {
        ProjectFile file = requireFile(fileId);
        if (canAccessAll() || Objects.equals(file.getUserId(), currentUserId())) {
            return file;
        }
        if (TASK_TYPE.equals(file.getType()) || TEMPLATE_TYPE.equals(file.getType())) {
            requireTaskManage(file.getPtId());
        } else {
            requireProjectManage(file.getProjectId() == null ? file.getPtId() : file.getProjectId());
        }
        return file;
    }

    public void requireFileRead(Collection<String> fileIds) {
        safeCollection(fileIds).forEach(this::requireFileRead);
    }

    public void requireFileManage(Collection<String> fileIds) {
        safeCollection(fileIds).forEach(this::requireFileManage);
    }

    public void requireStageRead(String projectId) {
        requireProjectRead(projectId);
    }

    public void requireStageManage(String projectId, String stageId) {
        String resolvedProjectId = projectId;
        if (stageId != null && !stageId.trim().isEmpty()) {
            ProjectStage stage = projectStageMapper.selectById(stageId);
            if (stage == null) {
                throw notFound();
            }
            if (resolvedProjectId != null && !resolvedProjectId.trim().isEmpty()
                    && !Objects.equals(resolvedProjectId, stage.getProjectId())) {
                throw forbidden();
            }
            resolvedProjectId = stage.getProjectId();
        }
        requireProjectManage(resolvedProjectId);
    }

    public boolean canAccessAll() {
        return SecurityUtils.isAdmin(currentUserId()) || hasRole(ROLE_OPS_LEAD);
    }

    public void requireOperationsManage() {
        if (!canAccessAll()) {
            throw forbidden();
        }
    }

    private Project requireProject(String projectId) {
        if (projectId == null || projectId.trim().isEmpty()) {
            throw notFound();
        }
        Project project = projectMapper.selectById(projectId);
        if (project == null || Objects.equals(project.getDeleted(), 1)) {
            throw notFound();
        }
        return project;
    }

    private ProjectTask requireTask(String taskId) {
        if (taskId == null || taskId.trim().isEmpty()) {
            throw notFound();
        }
        ProjectTask task = projectTaskMapper.selectById(taskId);
        if (task == null || Objects.equals(task.getDeleted(), 1)) {
            throw notFound();
        }
        return task;
    }

    private ProjectFile requireFile(String fileId) {
        if (fileId == null || fileId.trim().isEmpty()) {
            throw notFound();
        }
        ProjectFile file = projectFileMapper.selectById(fileId);
        if (file == null || Objects.equals(file.getDeleted(), 1)) {
            throw notFound();
        }
        return file;
    }

    private boolean isProjectMember(String projectId, Long userId) {
        return isMember(projectId, PROJECT_TYPE, userId);
    }

    private boolean isTaskMember(String taskId, Long userId) {
        return isMember(taskId, TASK_TYPE, userId);
    }

    private boolean isMember(String objectId, String type, Long userId) {
        LambdaQueryWrapper<ProjectMember> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(ProjectMember::getPtId, objectId)
                .eq(ProjectMember::getType, type)
                .eq(ProjectMember::getUserId, userId);
        return projectMemberMapper.selectCount(wrapper) > 0;
    }

    private boolean hasRole(String roleKey) {
        List<SysRole> roles = SecurityUtils.getLoginUser().getUser().getRoles();
        return roles != null && roles.stream().anyMatch(role -> Objects.equals(roleKey, role.getRoleKey()));
    }

    private Long currentUserId() {
        return SecurityUtils.getUserId();
    }

    private Collection<String> safeCollection(Collection<String> values) {
        return values == null ? Collections.emptyList() : values;
    }

    private ServiceException forbidden() {
        return new ServiceException("无权访问该应用或工单", HttpStatus.FORBIDDEN);
    }

    private ServiceException notFound() {
        return new ServiceException("应用、工单或附件不存在", HttpStatus.NOT_FOUND);
    }
}
