import type { Directive } from 'vue'
import { useAuthStore } from '@/stores/auth'

export const permDirective: Directive<HTMLElement, string> = {
  mounted(el, binding) {
    const auth = useAuthStore()
    if (binding.value && !auth.hasPerm(binding.value)) {
      el.parentNode?.removeChild(el)
    }
  },
}
