package com.laigeoffer.pmhub.web.controller.project;

import com.laigeoffer.pmhub.common.core.domain.AjaxResult;
import com.laigeoffer.pmhub.common.constant.HttpStatus;
import com.laigeoffer.pmhub.common.exception.ServiceException;
import com.laigeoffer.pmhub.common.utils.StringUtils;
import com.laigeoffer.pmhub.common.utils.file.FileUtils;
import com.laigeoffer.pmhub.project.domain.ProjectFile;
import com.laigeoffer.pmhub.project.domain.vo.project.file.FileVO;
import com.laigeoffer.pmhub.project.domain.vo.project.file.ProjectFileIdsVO;
import com.laigeoffer.pmhub.project.domain.vo.project.file.ProjectFileReqVO;
import com.laigeoffer.pmhub.project.service.ApplicationAccessService;
import com.laigeoffer.pmhub.project.service.ProjectFileService;
import com.laigeoffer.pmhub.project.service.file.UploadFileFactory;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

import static com.laigeoffer.pmhub.common.core.domain.AjaxResult.error;
import static com.laigeoffer.pmhub.common.utils.SecurityUtils.getLoginUser;

/**
 * @author canghe
 * @date 2022-12-15 17:36
 */
@Slf4j
@RestController
@RequestMapping("/project/file")
public class ProjectFileController {

    @Autowired
    private ProjectFileService projectFileService;

    @Autowired
    private UploadFileFactory uploadFileFactory;
    @Autowired
    private ApplicationAccessService applicationAccessService;

    /**
     * 文件列表
     *
     * @param projectReqVO
     * @return
     */
    @PostMapping("/list")
    @PreAuthorize("@ss.hasPermi('project:file:queryFileList')")
    public AjaxResult queryFileList(@RequestBody ProjectFileReqVO projectReqVO) {
        applicationAccessService.requireFileList(projectReqVO.getType(), projectReqVO.getId());
        return AjaxResult.success(projectFileService.queryFileList(projectReqVO));
    }

    /**
     * 文件上传
     *
     * @param file
     * @param id
     * @param type
     * @return
     * @throws Exception
     */
    @PostMapping("/upload")
    public AjaxResult upload(@RequestParam("file") MultipartFile file, @RequestParam("id") String id, @RequestParam("type") String type) throws Exception {
        applicationAccessService.requireFileUpload(type, id);
        if (!file.isEmpty()) {
            return AjaxResult.success(uploadFileFactory.execute(type, getLoginUser(), file, id));
        }
        return error("上传文件异常，请联系管理员");
    }

    @PostMapping("/rename")
    @PreAuthorize("@ss.hasPermi('project:file:rename')")
    public AjaxResult rename(@RequestBody ProjectFileReqVO projectFileReqVO) {
        applicationAccessService.requireFileManage(projectFileReqVO.getProjectFileId());
        projectFileService.rename(projectFileReqVO);
        return AjaxResult.success();
    }

    /**
     * 批量删除文件
     *
     * @param projectFileIdsVO
     * @return
     */
    @PostMapping("/delete")
    @PreAuthorize("@ss.hasPermi('project:file:delete')")
    public AjaxResult deleteFileList(@RequestBody ProjectFileIdsVO projectFileIdsVO) {
        List<String> fileIds = projectFileIdsVO.getFileVOList().stream()
                .map(FileVO::getProjectFileId)
                .collect(Collectors.toList());
        applicationAccessService.requireFileManage(fileIds);
        projectFileService.deleteFileList(projectFileIdsVO);
        return AjaxResult.success();
    }

    /**
     * 下载文件
     *
     * @param fileUrl
     * @param projectFileId
     * @param response
    */
    @PostMapping("/download")
    @PreAuthorize("@ss.hasPermi('project:file:queryFileList')")
    public void downloadFile(@RequestParam("fileUrl") String fileUrl, @RequestParam("projectFileId") String projectFileId, HttpServletResponse response) {
        try {
            ProjectFile projectFile = applicationAccessService.requireFileRead(projectFileId);
            if (!FileUtils.checkAllowDownload(projectFile.getFileName())) {
                throw new Exception(StringUtils.format("文件名称({})非法，不允许下载", projectFile.getFileName()));
            }
            response.setContentType(MediaType.APPLICATION_OCTET_STREAM_VALUE);
            FileUtils.setAttachmentResponseHeader(response, projectFile.getFileName());
            FileUtils.writeBytes(projectFile.getPathName(), response);
        } catch (Exception e) {
            log.error("下载文件失败", e);
        }
    }

    /**
     * 批量下载文件
     *
     * @param projectFileIds
     * @return
    */
    @PostMapping("/batchDownload")
    @PreAuthorize("@ss.hasPermi('project:file:queryFileList')")
    public void downloadFileList(@RequestParam("projectFileIds") String projectFileIds, HttpServletResponse response) throws IOException {
        List<String> fileIds = Arrays.stream(projectFileIds.split(","))
                .filter(StringUtils::isNotBlank)
                .collect(Collectors.toList());
        if (fileIds.isEmpty()) {
            throw new ServiceException("未选择需要批量下载的文件", HttpStatus.BAD_REQUEST);
        }
        applicationAccessService.requireFileRead(fileIds);
        List<ProjectFile> projectFiles = projectFileService.listByIds(fileIds);
        List<String> pathNames = projectFiles.stream().map(ProjectFile::getPathName).collect(Collectors.toList());
        String filenames = URLEncoder.encode("opshub-files.zip", "UTF-8");
        response.setContentType("application/zip");
        response.setHeader("Content-disposition", "attachment;filename=" + filenames + ";filename*=utf-8''" + filenames);
        projectFileService.batchDownload(pathNames, response.getOutputStream());
    }

}
