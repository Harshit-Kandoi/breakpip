import React, { useEffect, useRef } from 'react';

const DURATION_MS = 1100;
const COUNT = 48;

/** One short burst of confetti from the buddy when a break streak is completed. */
export const StreakBurst: React.FC<{ onDone: () => void }> = ({ onDone }) => {
  const ref = useRef<HTMLCanvasElement>(null);
  const done = useRef(onDone);
  useEffect(() => { done.current = onDone; });

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx || window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      done.current();
      return undefined;
    }
    const scale = window.devicePixelRatio || 1;
    const { innerWidth: width, innerHeight: height } = window;
    canvas.width = width * scale;
    canvas.height = height * scale;
    ctx.scale(scale, scale);
    const buddy = document.querySelector('.buddy-container')?.getBoundingClientRect();
    const x = buddy ? buddy.left + buddy.width / 2 : width / 2;
    const y = buddy ? buddy.top + buddy.height / 3 : height * 0.7;
    const theme = getComputedStyle(document.documentElement).getPropertyValue('--theme-primary').trim();
    const colors = [theme || '#10b981', '#fbbf24', '#10b981', '#f8fafc'];
    const particles = Array.from({ length: COUNT }, (_, i) => ({
      angle: -Math.PI / 2 + (Math.random() - 0.5) * Math.PI * 1.2,
      speed: 120 + Math.random() * 200,
      size: 3 + Math.random() * 3,
      color: colors[i % colors.length],
    }));
    let frame = 0;
    let startedAt: number | null = null;
    const draw = (now: number): void => {
      startedAt ??= now;
      const t = (now - startedAt) / 1000;
      const life = (now - startedAt) / DURATION_MS;
      if (life >= 1) { done.current(); return; }
      ctx.clearRect(0, 0, width, height);
      ctx.globalAlpha = 1 - life * life;
      for (const p of particles) {
        ctx.fillStyle = p.color;
        ctx.fillRect(x + Math.cos(p.angle) * p.speed * t, y + Math.sin(p.angle) * p.speed * t + 210 * t * t, p.size, p.size);
      }
      frame = requestAnimationFrame(draw);
    };
    frame = requestAnimationFrame(draw);
    return () => cancelAnimationFrame(frame);
  }, []);

  return <canvas ref={ref} className="streak-burst" aria-hidden="true" />;
};
