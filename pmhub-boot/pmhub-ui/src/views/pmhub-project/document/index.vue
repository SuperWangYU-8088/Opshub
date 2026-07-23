<template>
  <div v-loading="loading" class="app-container">
    <div class="search-wrapper">
      <el-form ref="searchForm" :inline="true" :model="query">
        <el-form-item label="应用" prop="keyword">
          <el-input
            v-model="query.keyword"
            clearable
            placeholder="请输入应用名称或编码"
            @keyup.enter.native="handleSearch"
          />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSearch">查询</el-button>
          <el-button @click="handleReset">重置</el-button>
        </el-form-item>
      </el-form>
    </div>

    <div class="table-wrapper">
      <el-table :data="tableData">
        <el-table-column label="应用编码" prop="projectCode" align="center" />
        <el-table-column label="应用名称" prop="projectName" align="center" />
        <el-table-column label="运行环境" prop="stageName" align="center" />
        <el-table-column label="负责人" prop="nickName" align="center" />
        <el-table-column label="状态" prop="statusName" align="center" />
        <el-table-column label="操作" align="center" width="140">
          <template slot-scope="scope">
            <el-button type="text" @click="openDocuments(scope.row)">管理文档</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager-wrapper">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next, jumper"
          :page-sizes="[10, 20, 50]"
          :total="total"
          :page-size="query.pageSize"
          :current-page="query.pageNum"
          @size-change="handleSizeChange"
          @current-change="handleCurrentChange"
        />
      </div>
    </div>
  </div>
</template>

<script>
import { getProjectListApi } from '@/api/pmhub-project/my-project'

export default {
  name: 'ApplicationDocument',
  data() {
    return {
      loading: false,
      total: 0,
      tableData: [],
      query: {
        pageNum: 1,
        pageSize: 10,
        keyword: '',
        type: 'my'
      }
    }
  },
  created() {
    this.getList()
  },
  methods: {
    getList() {
      this.loading = true
      getProjectListApi(this.query)
        .then((res) => {
          this.tableData = res.data.list
          this.total = res.data.total
        })
        .catch(() => {
          this.tableData = []
          this.total = 0
        })
        .finally(() => {
          this.loading = false
        })
    },
    handleSearch() {
      this.query.pageNum = 1
      this.getList()
    },
    handleReset() {
      this.$refs.searchForm.resetFields()
      this.query.pageNum = 1
      this.getList()
    },
    handleSizeChange(pageSize) {
      this.query.pageSize = pageSize
      this.query.pageNum = 1
      this.getList()
    },
    handleCurrentChange(pageNum) {
      this.query.pageNum = pageNum
      this.getList()
    },
    openDocuments(row) {
      this.$router.push({
        path: '/pmhub-project/my-project/info',
        query: { projectId: row.projectId, tab: '文件' }
      })
    }
  }
}
</script>

<style scoped lang="scss">
.search-wrapper,
.table-wrapper {
  padding: 16px;
  background: #fff;
  border: 1px solid #ebeef5;
}

.search-wrapper {
  margin-bottom: 16px;
  padding-bottom: 0;
}

.pager-wrapper {
  margin-top: 16px;
  text-align: right;
}
</style>
