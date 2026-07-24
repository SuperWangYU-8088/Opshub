package com.laigeoffer.pmhub.security;

import com.laigeoffer.pmhub.common.core.domain.entity.SysRole;
import com.laigeoffer.pmhub.common.core.domain.entity.SysUser;
import com.laigeoffer.pmhub.common.core.domain.model.LoginUser;
import com.laigeoffer.pmhub.common.exception.ServiceException;
import com.laigeoffer.pmhub.common.utils.SecurityUtils;
import com.laigeoffer.pmhub.project.domain.Project;
import com.laigeoffer.pmhub.project.domain.ProjectMember;
import com.laigeoffer.pmhub.project.domain.ProjectTask;
import com.laigeoffer.pmhub.project.mapper.ProjectFileMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectMemberMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectStageMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectTaskMapper;
import com.laigeoffer.pmhub.project.service.ApplicationAccessService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.MockedStatic;

import java.util.Collections;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.mockStatic;
import static org.mockito.Mockito.when;

class ApplicationAccessServiceTest {

    private ProjectMapper projectMapper;
    private ProjectTaskMapper taskMapper;
    private ProjectMemberMapper memberMapper;
    private ApplicationAccessService accessService;

    @BeforeEach
    void setUp() {
        projectMapper = mock(ProjectMapper.class);
        taskMapper = mock(ProjectTaskMapper.class);
        memberMapper = mock(ProjectMemberMapper.class);
        accessService = new ApplicationAccessService(projectMapper, taskMapper, mock(ProjectFileMapper.class),
                memberMapper, mock(ProjectStageMapper.class));
    }

    @Test
    void outsiderCannotReadWorkOrder() {
        when(taskMapper.selectById("TASK-1")).thenReturn(task("TASK-1", "APP-1", "creator"));
        when(memberMapper.selectCount(any())).thenReturn(0L);
        try (MockedStatic<SecurityUtils> security = security(200L, "outsider")) {
            assertThrows(ServiceException.class, () -> accessService.requireTaskRead("TASK-1"));
        }
    }

    @Test
    void workOrderMemberCanReadWorkOrder() {
        when(taskMapper.selectById("TASK-1")).thenReturn(task("TASK-1", "APP-1", "creator"));
        when(memberMapper.selectCount(any())).thenReturn(1L);
        try (MockedStatic<SecurityUtils> security = security(200L, "member")) {
            assertDoesNotThrow(() -> accessService.requireTaskRead("TASK-1"));
        }
    }

    @Test
    void creatorCannotVerifyUnlessAlsoApplicationOwner() {
        when(taskMapper.selectById("TASK-1")).thenReturn(task("TASK-1", "APP-1", "creator"));
        Project project = new Project();
        project.setId("APP-1");
        project.setUserId(300L);
        project.setDeleted(0);
        when(projectMapper.selectById("APP-1")).thenReturn(project);
        when(memberMapper.selectCount(any())).thenReturn(0L);
        try (MockedStatic<SecurityUtils> security = security(200L, "creator")) {
            assertThrows(ServiceException.class, () -> accessService.requireTaskVerify("TASK-1"));
        }
    }

    @Test
    void assignedOperatorCanStartExecution() {
        ProjectTask task = task("TASK-1", "APP-1", "creator");
        task.setUserId(200L);
        when(taskMapper.selectById("TASK-1")).thenReturn(task);
        try (MockedStatic<SecurityUtils> security = security(200L, "operator")) {
            assertDoesNotThrow(() -> accessService.requireTaskTransition("TASK-1", "EXECUTING"));
        }
    }

    @Test
    void creatorCannotExecuteWorkAssignedToAnotherUser() {
        ProjectTask task = task("TASK-1", "APP-1", "creator");
        task.setUserId(300L);
        when(taskMapper.selectById("TASK-1")).thenReturn(task);
        try (MockedStatic<SecurityUtils> security = security(200L, "creator")) {
            assertThrows(ServiceException.class,
                    () -> accessService.requireTaskTransition("TASK-1", "EXECUTING"));
        }
    }

    @Test
    void applicationOwnerCanCloseWorkOrder() {
        ProjectTask task = task("TASK-1", "APP-1", "creator");
        when(taskMapper.selectById("TASK-1")).thenReturn(task);
        Project project = new Project();
        project.setId("APP-1");
        project.setUserId(200L);
        project.setDeleted(0);
        when(projectMapper.selectById("APP-1")).thenReturn(project);
        try (MockedStatic<SecurityUtils> security = security(200L, "owner")) {
            assertDoesNotThrow(() -> accessService.requireTaskTransition("TASK-1", "CLOSED"));
        }
    }

    private ProjectTask task(String id, String projectId, String creator) {
        ProjectTask task = new ProjectTask();
        task.setId(id);
        task.setProjectId(projectId);
        task.setCreatedBy(creator);
        task.setDeleted(0);
        return task;
    }

    private MockedStatic<SecurityUtils> security(Long userId, String username) {
        LoginUser loginUser = mock(LoginUser.class);
        SysUser user = new SysUser();
        user.setRoles(Collections.<SysRole>emptyList());
        when(loginUser.getUser()).thenReturn(user);
        MockedStatic<SecurityUtils> security = mockStatic(SecurityUtils.class);
        security.when(SecurityUtils::getUserId).thenReturn(userId);
        security.when(SecurityUtils::getUsername).thenReturn(username);
        security.when(SecurityUtils::getLoginUser).thenReturn(loginUser);
        security.when(() -> SecurityUtils.isAdmin(userId)).thenReturn(false);
        return security;
    }
}
