import { useEffect, useState } from 'react'
import { supabase } from '../lib/supabase'
import type { SliceRow } from '../types'

export function useMapSlice(year: number) {
  const [data, setData] = useState<SliceRow[]>([])

  useEffect(() => {
    let cancelled = false
    supabase
      .rpc('get_slice', { p_year: year })
      .then(({ data: rows, error }) => {
        if (cancelled || error || !rows) return
        setData(rows as SliceRow[])
      })
    return () => { cancelled = true }
  }, [year])

  return data
}
