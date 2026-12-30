cd /root/neb; A=${A:-0.6}; L=8.0; C=${C:-0.6}
P="crop=1080:660:X:315,eq=gamma=1.14"
ffmpeg -nostdin -v error -y -loop 1 -framerate 30 -t 13.8 -i sfondo.png -ss $A -t 5.8 -i nb3b.mp4 -ss $A -t 5.8 -i nb3a.mp4 -ss $C -t $L -i nb2b.mp4 -ss $C -t $L -i nb2a.mp4 -loop 1 -framerate 30 -t 3.2 -i fine.png -i musica.wav -filter_complex "
[1]fps=30,${P/X/${X3:-60}}[o1];[2]fps=30,${P/X/${X3:-60}}[m1];[3]fps=30,${P/X/${X2:-60}}[o2];[4]fps=30,${P/X/${X2:-60}}[m2];
[o1][o2]concat=n=2:v=1:a=0[o];[m1][m2]concat=n=2:v=1:a=0[m];
[0][o]overlay=0:262:shortest=1[x];[x][m]overlay=0:1030:shortest=1,format=yuv420p,settb=1/30[v1];[5]format=yuv420p,settb=1/30[v2];
[v1][v2]xfade=transition=fade:duration=0.5:offset=13.3[v];[6]atrim=0:16.5,afade=t=out:st=13.9:d=2.4,loudnorm=I=-16:TP=-1.5[a]" -map "[v]" -map "[a]" -r 30 -c:v libx264 -crf 17 -preset medium -pix_fmt yuv420p -c:a aac -b:a 192k -ar 48000 -movflags +faststart -t 16.5 t.mp4 && mv t.mp4 Living-Zebes-Nebbia.mp4
ffmpeg -nostdin -v error -y -i Living-Zebes-Nebbia.mp4 -vf "fps=0.8,scale=270:-1,tile=8x2" -frames:v 1 fg.jpg; ls -la Living-Zebes-Nebbia.mp4
