"""look.sample left out the last small copy of a picture (black surfaces, black spots). Corrected copy for this set only"""
import inspect, look
s = inspect.getsource(look.sample).replace('int(lv.max()) + 1)', 'int(lv.max()) + 2)'); exec(s, look.__dict__)
