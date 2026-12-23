import io
D='prompts/rascunho-primordial-natureza/'
s=io.open(D+'cenas_corpo.html',encoding='utf-8').read().replace('#COMUM#\n',io.open(D+'comum.glsl',encoding='utf-8').read())
io.open(D+'cenas.html','w',encoding='utf-8',newline='\n').write(s)
