# 운동화 "삐익" 소리 만들기: 높은 음이 살짝 오르내리고, 고무가 붙었다 미끄러지며 (60번/초) 떨린다
import numpy as np, wave, subprocess, sys, os
SR = 44100
def squeak(dur, f0, f1, f2, seed):
    r = np.random.default_rng(seed)
    t = np.arange(int(SR * dur)) / SR
    x = t / dur
    f = f0 + (f1 - f0) * np.sin(np.pi * np.minimum(x * 1.3, 1)) + (f2 - f0) * x ** 2
    f *= 1 + 0.012 * np.sin(2 * np.pi * 23 * t + r.random() * 6)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.45 * np.sin(2 * ph + 0.3) + 0.2 * np.sin(3 * ph + 1.1) + 0.08 * np.sin(5 * ph)
    rate = 58 + 14 * x
    slip = (np.cumsum(rate) / SR) % 1.0
    am = 0.6 + 0.4 * np.exp(-slip * 5)
    env = np.minimum(1, t / 0.008) * np.exp(-((x - 0.35) / 0.55) ** 2) * np.minimum(1, (1 - x) / 0.12)
    noise = r.normal(0, 1, len(t)); noise = np.convolve(noise, np.ones(6) / 6, "same")
    y = (tone * am + 0.06 * noise) * env
    return y / np.max(np.abs(y)) * 0.85
y = squeak(0.2, 2300, 2950, 2500, 3)
out = sys.argv[1] if len(sys.argv) > 1 else "."
w = wave.open(os.path.join(out, "squeak.wav"), "w"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((y * 32767).astype(np.int16).tobytes()); w.close()
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(out, "squeak.wav"), "-c:a", "libvorbis", "-q:a", "6", os.path.join(out, "squeak.ogg")], check=True)
os.remove(os.path.join(out, "squeak.wav"))
