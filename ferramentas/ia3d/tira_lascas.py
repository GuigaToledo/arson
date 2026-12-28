# tira_lascas.py entrada.glb saida.glb : só a peça principal da arma (tira sobras soltas do chão do desenho)
import sys,trimesh,numpy as np
s=trimesh.load(sys.argv[1],process=False); g=list(s.geometry.values()) if hasattr(s,'geometry') else [s]; assert len(g)==1; m=g[0]
w=trimesh.Trimesh(np.array(m.vertices),m.faces,process=False); w.merge_vertices(merge_tex=True,merge_norm=True)
c=max(trimesh.graph.connected_components(w.face_adjacency,nodes=np.arange(len(w.faces)),min_len=1),key=len); k=np.zeros(len(m.faces),bool); k[c]=1; m.update_faces(k); m.remove_unreferenced_vertices(); s.export(sys.argv[2]); print('ficou',k.sum(),'saiu',(~k).sum())
