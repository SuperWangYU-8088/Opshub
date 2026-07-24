package com.laigeoffer.pmhub.project.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.github.pagehelper.PageHelper;
import com.github.pagehelper.PageInfo;
import com.laigeoffer.pmhub.common.core.domain.entity.SysUser;
import com.laigeoffer.pmhub.common.enums.FileTypeEnum;
import com.laigeoffer.pmhub.common.exception.ServiceException;
import com.laigeoffer.pmhub.common.utils.SecurityUtils;
import com.laigeoffer.pmhub.common.utils.file.FileUtils;
import com.laigeoffer.pmhub.project.domain.vo.project.file.FileVO;
import com.laigeoffer.pmhub.project.domain.vo.project.file.ProjectFileIdsVO;
import com.laigeoffer.pmhub.project.domain.vo.project.file.ProjectFileReqVO;
import com.laigeoffer.pmhub.project.domain.vo.project.file.ProjectFileResVO;
import com.laigeoffer.pmhub.project.mapper.ProjectMemberMapper;
import com.laigeoffer.pmhub.project.domain.ProjectFile;
import com.laigeoffer.pmhub.project.mapper.ProjectFileMapper;
import com.laigeoffer.pmhub.project.mapper.ProjectTaskMapper;
import com.laigeoffer.pmhub.project.service.ProjectFileService;
import org.apache.commons.collections4.CollectionUtils;
import org.apache.commons.io.FilenameUtils;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.*;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * @author canghe
 * @date 2022-12-16 09:24
 */
@Service
public class ProjectFileServiceImpl extends ServiceImpl<ProjectFileMapper, ProjectFile> implements ProjectFileService {

    @Autowired
    private ProjectFileMapper projectFileMapper;
    @Autowired
    private ProjectMemberMapper projectMemberMapper;
    @Autowired
    private ProjectTaskMapper projectTaskMapper;


    @Override
    public PageInfo<ProjectFileResVO> queryFileList(ProjectFileReqVO projectFileReqVO) {


        PageHelper.startPage(projectFileReqVO.getPageNum(), projectFileReqVO.getPageSize());
        List<ProjectFileResVO> files = new ArrayList<>(10);
        if (StringUtils.isNotBlank(projectFileReqVO.getType())) {
            switch (projectFileReqVO.getType()) {
                case "project":
                    files = projectFileMapper.queryProjectFileList(projectFileReqVO);
                    break;
                case "task":
                    files = projectFileMapper.queryTaskFileList(projectFileReqVO);
                    break;
                case "template":
                    files = projectFileMapper.queryTemplateFileList(projectFileReqVO);
                    break;
            }
        } else {
            files = projectFileMapper.queryFileList(projectFileReqVO);
        }

        if (CollectionUtils.isNotEmpty(files)) {
            List<Long> userIds = files.stream().map(ProjectFileResVO::getUserId).distinct().collect(Collectors.toList());
            List<SysUser> sysUsers = projectMemberMapper.selectUserById(userIds);
            Map<Long, List<SysUser>> map = sysUsers.stream().collect(Collectors.groupingBy(SysUser::getUserId));
            files.forEach(a -> {
                if (FileTypeEnum.P.getStatus().equals(a.getType())) {
                    a.setName(a.getProjectName());
                } else if (FileTypeEnum.T.getStatus().equals(a.getType())) {
                    a.setName(projectTaskMapper.selectById(a.getPtId()).getTaskName());
                }
                a.setNickName(map.get(a.getUserId()).get(0).getNickName());
                a.setTypeName(FileTypeEnum.getStatusNameByStatus(a.getType()));
            });
        }

        return new PageInfo<>(files);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteFileList(ProjectFileIdsVO projectFileIdsVO) {
        if (CollectionUtils.isNotEmpty(projectFileIdsVO.getFileVOList())) {
            List<String> ids = projectFileIdsVO.getFileVOList().stream().map(FileVO::getProjectFileId).collect(Collectors.toList());
            List<ProjectFile> projectFiles = projectFileMapper.selectBatchIds(ids);
            List<String> urls = projectFiles.stream().map(ProjectFile::getPathName).collect(Collectors.toList());
            projectFileMapper.deleteBatchIds(ids);
            urls.forEach(FileUtils::deleteFile);
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void rename(ProjectFileReqVO projectFileReqVO) {
        ProjectFile projectFile = projectFileMapper.selectById(projectFileReqVO.getProjectFileId());
        String requestedName = StringUtils.trim(projectFileReqVO.getFileName());
        if (StringUtils.isBlank(requestedName)
                || requestedName.contains("..")
                || requestedName.contains("/")
                || requestedName.contains("\\")
                || requestedName.chars().anyMatch(value -> value < 32 || value == 127)
                || !FileUtils.checkAllowDownload(requestedName)) {
            throw new ServiceException("文件名不合法");
        }
        String oldExtension = FilenameUtils.getExtension(projectFile.getFileName());
        String newExtension = FilenameUtils.getExtension(requestedName);
        if (!StringUtils.equalsIgnoreCase(oldExtension, newExtension)) {
            throw new ServiceException("重命名不能修改文件类型");
        }

        Path oldPath = new File(projectFile.getPathName()).toPath().toAbsolutePath().normalize();
        Path parent = oldPath.getParent();
        if (parent == null) {
            throw new ServiceException("文件路径不合法");
        }
        Path newPath = parent.resolve(requestedName).normalize();
        if (!parent.equals(newPath.getParent())) {
            throw new ServiceException("文件路径不合法");
        }
        if (Files.exists(newPath)) {
            throw new ServiceException("file exists");
        }
        try {
            Files.move(oldPath, newPath);
        } catch (IOException exception) {
            throw new ServiceException("文件重命名失败");
        }
        projectFile.setPathName(newPath.toString());
        projectFile.setFileUrl(projectFile.getFileUrl().substring(0, projectFile.getFileUrl().lastIndexOf("/") + 1) + requestedName);
        projectFile.setFileName(requestedName);
        projectFile.setUpdatedBy(SecurityUtils.getUsername());
        projectFile.setUpdatedTime(new Date());
        projectFileMapper.updateById(projectFile);
    }

    @Override
    public void batchDownload(List<String> paths, OutputStream outputStream) throws IOException {
        ZipOutputStream zipOut = new ZipOutputStream(outputStream);
        for (String path : paths) {
            fileToZip(path.replaceAll("/profile", ""), zipOut);
        }
        zipOut.finish();
        zipOut.flush();
    }

    private static void fileToZip(String filePath, ZipOutputStream zipOut) throws IOException {
        // 需要压缩的文件
        File file = new File(filePath);
        // 获取文件名称,如果有特殊命名需求,可以将参数列表拓展,传fileName
        String documents = file.getName();
        try (BufferedInputStream bufferStream = new BufferedInputStream(new FileInputStream(filePath), 1024 * 10)) {
            byte[] bufferArea = new byte[1024 * 10];
            zipOut.putNextEntry(new ZipEntry(documents));
            int length;
            while ((length = bufferStream.read(bufferArea)) != -1) {
                zipOut.write(bufferArea, 0, length);
            }
            zipOut.closeEntry();
        }
    }

}
