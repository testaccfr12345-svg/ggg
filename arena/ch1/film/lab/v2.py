"""v2.py pack|table|cues|bake_test ... : runs a script of the lab on the short film (film_v2). output in ../player_v2/"""
import sys,os,runpy; os.environ['OUT']='../player_v2/'; os.environ['V2']='1'; os.makedirs('../player_v2',exist_ok=True)
n=sys.argv[1]; sys.argv=[n+'.py']+sys.argv[2:]
if n!='cues': import film_v2 # puts the new times into film2 (cues.py asks film2 for the old ones)
runpy.run_path(n+'.py',run_name='__main__')
