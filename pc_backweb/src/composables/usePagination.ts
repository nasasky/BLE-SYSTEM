import { computed, ref, watch, type Ref } from 'vue'

export function usePagination<T>(source: Ref<T[]>, defaultSize = 10) {
  const page = ref(1)
  const pageSize = ref(defaultSize)

  const total = computed(() => source.value.length)

  const pagedData = computed(() => {
    const start = (page.value - 1) * pageSize.value
    return source.value.slice(start, start + pageSize.value)
  })

  // Clamp page when filtered list shrinks.
  watch(total, (val) => {
    const maxPage = Math.max(1, Math.ceil(val / pageSize.value))
    if (page.value > maxPage) {
      page.value = maxPage
    }
  })

  function resetPage() {
    page.value = 1
  }

  return { page, pageSize, total, pagedData, resetPage }
}
