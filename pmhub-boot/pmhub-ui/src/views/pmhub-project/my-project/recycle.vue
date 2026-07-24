<template>
  <my-project :is-recycle-view="true" />
</template>

<script>
import MyProject from './index.vue'

export default {
  name: 'OpsApplicationRecycle',
  components: { MyProject }
}
</script>
