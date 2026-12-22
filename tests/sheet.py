import sys,cv2,numpy as np
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]);I=[]
for n in sys.argv[4:]:
    i=cv2.imread(f'shots/{n}.ppm');i=cv2.resize(i,(w,w*i.shape[0]//i.shape[1]),interpolation=cv2.INTER_AREA);cv2.putText(i,n,(6,16),0,.45,(255,255,255),1);I.append(i)
while len(I)%c:I.append(np.zeros_like(I[0]))
cv2.imwrite(o,np.vstack([np.hstack(I[k:k+c]) for k in range(0,len(I),c)]),[1,90])
