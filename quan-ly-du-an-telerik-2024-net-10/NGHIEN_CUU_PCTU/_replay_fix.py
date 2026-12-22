from pathlib import Path
p=Path('tests/test_v4.py')
s=p.read_text('utf-8-sig').replace("z.loc[5:,","z.loc[5:,['hours','late']]=[900,1]\n    z.loc[6:,").replace("        example(tmp_path/n)","        import subprocess,sys\n        subprocess.run([sys.executable,'-c','from src_nc.vi_du_video import example;from pathlib import Path;import sys;example(Path(sys.argv[1]))',str(tmp_path/n)],check=True)")
p.write_text(s,'utf8')
