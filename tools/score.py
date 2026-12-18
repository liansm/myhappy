import numpy as np, wave
rng=np.random.default_rng(982)
sr=24000
def write(name,y):
 with wave.open('Light/Assets/Audio/'+name+'.wav','wb') as f:
  f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes(np.int16(np.clip(y,-1,1)*32000).tobytes())
def tone(target,start,midi,length,gain):
 t=np.arange(int(sr*length))/sr
 freq=440*2**((midi-69)/12)
 z=np.zeros_like(t)
 for h,v in [(1,1),(2,.27),(3,.14),(4,.05),(5,.03)]:
  z+=v*np.sin(t*freq*np.pi*2*h*(1+.0002*h))*np.exp(-t*(.66+.32*h))
 z*=np.minimum(1,t*42)*np.minimum(1,(length-t)*4)*gain
 target[(np.arange(len(t))+int(sr*start))%len(target)]+=z
piece=np.zeros(sr*32)
for k,(chord,mel) in enumerate(zip([[48,55,64,71],[43,55,62,67],[45,52,60,67],[41,53,60,69],[48,55,64,71],[47,55,62,67],[45,52,60,67],[41,48,55,64]],[[76,74,71],[67,69],[72,76,79],[76,72],[76,79,83],[81,79,74],[76,72,69],[67,71]])):
 for j,n in enumerate(chord):tone(piece,k*4+.38*j,n,4,.102-.012*j)
 for j,n in enumerate(mel):tone(piece,k*4+.23+1.04*j,n,3,.103)
write('music',piece)
chime=np.zeros(sr*3)
for j,n in enumerate([79,83,86,91]):tone(chime,.135*j,n,2.4,.145)
write('chime',chime)
rain=rng.normal(size=sr*8)
def smooth(signal,w):return sum(np.roll(signal,i) for i in range(w))/w
drops=smooth(rain,25)*.25+smooth(rain,3)*.025
for n in range(138):
 tone(drops,rng.uniform(0,8),rng.integers(84,100),rng.uniform(.06,.23),rng.uniform(.006,.022))
write('rain',drops)
birds=smooth(rain,90)*.21
for k in [1.1,1.34,1.5,6.1,6.6]:
 t=np.arange(4200)/sr
 birds[int(k*sr):int(k*sr)+len(t)]+=.016*np.sin((1900+2700*t+50*np.sin(t*51))*np.pi*2*t)*np.sin(np.pi*t/.175)**3
write('birds',birds)
