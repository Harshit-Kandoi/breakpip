import React, { useEffect, useRef, useState } from 'react';

const HOLD_MS = 800;
const HINT_MS = 1600;

interface HoldButtonProps {
  className?: string;
  label: string;
  onConfirm: () => void;
}

/**
 * Press and hold (pointer, Space or Enter) to confirm. Screen readers and voice control can't
 * hold, so their plain click arms the button and a second one confirms.
 */
export const HoldButton: React.FC<HoldButtonProps> = ({ className = '', label, onConfirm }) => {
  const [phase, setPhase] = useState<'idle' | 'holding' | 'hint' | 'armed'>('idle');
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const holding = useRef(false);

  useEffect(() => () => clearTimeout(timer.current), []);

  const reset = (): void => {
    clearTimeout(timer.current);
    holding.current = false;
    setPhase('idle');
  };
  const start = (): void => {
    clearTimeout(timer.current);
    holding.current = true;
    setPhase('holding');
    timer.current = setTimeout(() => { reset(); onConfirm(); }, HOLD_MS);
  };
  // Let go too early: say what the button wants.
  const release = (): void => {
    if (!holding.current) return;
    reset();
    setPhase('hint');
    timer.current = setTimeout(() => setPhase('idle'), HINT_MS);
  };
  const isHoldKey = (key: string): boolean => key === ' ' || key === 'Enter';

  return (
    <button
      type="button"
      className={`${className} hold-btn ${phase === 'holding' ? 'holding' : ''}`}
      style={{ '--hold-ms': `${HOLD_MS}ms` } as React.CSSProperties}
      title={`Hold to ${label.toLowerCase()}`}
      onPointerDown={(e) => { if (e.button === 0) start(); }}
      onPointerUp={release}
      onPointerLeave={() => { if (holding.current) reset(); }}
      onPointerCancel={reset}
      onBlur={reset}
      onContextMenu={(e) => e.preventDefault()}
      onKeyDown={(e) => {
        if (e.key === 'Escape') reset();
        if (!isHoldKey(e.key)) return;
        e.preventDefault(); // no click from the key: only a finished hold counts
        if (!e.repeat) start();
      }}
      onKeyUp={(e) => { if (isHoldKey(e.key)) { e.preventDefault(); release(); } }}
      onClick={(e) => {
        if (e.detail !== 0) return; // a mouse or touch click: handled by the hold
        if (phase === 'armed') { reset(); onConfirm(); }
        else setPhase('armed');
      }}
    >
      <span aria-live="polite">
        {phase === 'holding' ? 'Keep holding' : phase === 'hint' ? `Hold to ${label.toLowerCase()}` : phase === 'armed' ? 'Press again' : label}
      </span>
    </button>
  );
};
