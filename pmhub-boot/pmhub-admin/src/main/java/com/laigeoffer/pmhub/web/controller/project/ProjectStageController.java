package com.laigeoffer.pmhub.web.controller.project;

import com.laigeoffer.pmhub.common.core.domain.AjaxResult;
import com.laigeoffer.pmhub.project.domain.vo.project.ProjectVO;
import com.laigeoffer.pmhub.project.domain.vo.project.stage.ProjectStageVO;
import com.laigeoffer.pmhub.project.service.ProjectStageService;
import com.laigeoffer.pmhub.project.service.ApplicationAccessService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

/**
 * @author canghe
 * @date 2022-12-19 16:35
 */

@RestController
@RequestMapping("/project/stage")
public class ProjectStageController {
    @Autowired
    private ProjectStageService projectStageService;
    @Autowired
    private ApplicationAccessService applicationAccessService;

    /**
     * 根据项目id查询项目阶段
     * @param projectVO
     * @return
     */
    @PreAuthorize("@ss.hasPermi('project:stage:list')")
    @PostMapping("/list")
    public AjaxResult list(@RequestBody ProjectVO projectVO) {
        applicationAccessService.requireStageRead(projectVO.getProjectId());
        return AjaxResult.success(projectStageService.list(projectVO));
    }

    /**
     * 添加阶段
     * @param projectStageVO
     * @return
     */
    @PreAuthorize("@ss.hasPermi('project:stage:add')")
    @PostMapping("/add")
    public AjaxResult add(@RequestBody ProjectStageVO projectStageVO) {
        applicationAccessService.requireStageManage(projectStageVO.getProjectId(), null);
        projectStageService.add(projectStageVO);
        return AjaxResult.success();
    }
    /**
     * 添加阶段
     * @param projectStageVO
     * @return
     */
    @PreAuthorize("@ss.hasPermi('project:stage:edit')")
    @PostMapping("/edit")
    public AjaxResult edit(@RequestBody ProjectStageVO projectStageVO) {
        applicationAccessService.requireStageManage(projectStageVO.getProjectId(), projectStageVO.getStageId());
        projectStageService.edit(projectStageVO);
        return AjaxResult.success();
    }

    /**
     * 删除阶段
     * @param projectStageVO
     * @return
     */
    @PreAuthorize("@ss.hasPermi('project:stage:delete')")
    @DeleteMapping("/delete")
    public AjaxResult delete(@RequestBody ProjectStageVO projectStageVO) {
        applicationAccessService.requireStageManage(projectStageVO.getProjectId(), projectStageVO.getStageId());
        if (projectStageService.selectTaskByStageId(projectStageVO.getStageId())) {
            return AjaxResult.error("该阶段下存在任务，不允许删除");
        }
        projectStageService.delete(projectStageVO);
        return AjaxResult.success();
    }
}
