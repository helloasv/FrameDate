"""Smoke test for the ephemeral CI device. Uses only synthetic app state."""
from pathlib import Path
from subprocess import check_output
import re
import time
from xml.etree import ElementTree

package = 'io.github.helloasv.framedate'


def adb(*args):
    return check_output(['adb', *args], timeout=30)


def screen(name):
    data = adb('exec-out', 'screencap', '-p')
    assert data.startswith(b'\x89PNG')
    Path('screenshots', name+'.png').write_bytes(data)


def find(*labels):
    for _ in range(4):
        time.sleep(0.6)
        adb('shell', 'uiautomator', 'dump', '/sdcard/frame.xml')
        doc = ElementTree.fromstring(adb('exec-out', 'cat', '/sdcard/frame.xml'))
        for node in doc.iter('node'):
            if node.get('package') == package and node.get('text') in labels:
                return node
    screen('unexpected')
    raise AssertionError((labels,[n.get('text') for n in doc.iter('node') if n.get('package')==package]))


def tap(*labels):
    node = find(*labels)
    x, y, right, bottom = map(int, re.findall(r'\d+', node.get('bounds')))
    adb('shell', 'input', 'tap', str((x+right)//2), str((y+bottom)//2))


adb('shell', 'am', 'start', '-W', '-n', package+'/.MainActivity')
find('日签', 'Daily card')
screen('01-home')
tap('日签', 'Daily card')
find('小毛日签', 'Xiaomao · Daily')
screen('02-daily')
tap('‹ 返回', '‹ Back')
tap('设置', 'Settings')
find('‹ 返回', '‹ Back')
screen('03-settings')
tap('‹ 返回', '‹ Back')
tap('＋ 新建日子', '＋ Add a day')
find('保存', 'Save')
screen('04-create')
print('PASS: home, daily, return, settings, return, editor')
