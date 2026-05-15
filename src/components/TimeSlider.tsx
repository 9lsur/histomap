import { useCallback } from 'react'

interface Props {
  year: number
  min: number
  max: number
  onChange: (year: number) => void
}

function formatYear(y: number): string {
  return y < 0 ? `${Math.abs(y)} BCE` : `${y} CE`
}

export default function TimeSlider({ year, min, max, onChange }: Props) {
  const handleChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => onChange(Number(e.target.value)),
    [onChange],
  )

  return (
    <div style={containerStyle}>
      <span style={labelStyle}>{formatYear(year)}</span>
      <input
        type="range"
        min={min}
        max={max}
        value={year}
        onChange={handleChange}
        style={sliderStyle}
      />
    </div>
  )
}

const containerStyle: React.CSSProperties = {
  position: 'absolute',
  bottom: 32,
  left: '50%',
  transform: 'translateX(-50%)',
  display: 'flex',
  flexDirection: 'column',
  alignItems: 'center',
  gap: 8,
  background: 'var(--slider-bg)',
  borderRadius: 12,
  padding: '12px 24px',
  minWidth: 360,
  backdropFilter: 'blur(6px)',
  userSelect: 'none',
}

const labelStyle: React.CSSProperties = {
  color: '#e2d9f3',
  fontSize: 18,
  fontWeight: 600,
  letterSpacing: '0.04em',
  fontVariantNumeric: 'tabular-nums',
}

const sliderStyle: React.CSSProperties = {
  width: '100%',
  accentColor: 'var(--slider-accent)',
  cursor: 'pointer',
}
