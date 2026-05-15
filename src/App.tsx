import { useState } from 'react'
import HistoMap from './components/HistoMap'
import TimeSlider from './components/TimeSlider'

const YEAR_MIN = -3000
const YEAR_MAX = 2025

export default function App() {
  const [year, setYear] = useState(1000)

  return (
    <div style={{ position: 'relative', width: '100%', height: '100%' }}>
      <HistoMap year={year} />
      <TimeSlider year={year} min={YEAR_MIN} max={YEAR_MAX} onChange={setYear} />
    </div>
  )
}
