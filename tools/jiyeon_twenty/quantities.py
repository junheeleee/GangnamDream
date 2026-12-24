"""Compare the two banknotes, split repair bill, change, and timer before generic parsing."""
import re

# A sequence is significant here. E.g. the amount actually paid and the amount
# requested on the receipt must not trade places even if the sum is unchanged.
_PAIRS = (
    ("오만 원짜리 두 장", "五万ウォン札を二枚", "两张五万韩元", "兩張五萬韓元"),
    ("육만 삼천 원", "六万三千ウォン", "六万三千韩元", "六萬三千韓元"),
    ("삼만 칠천 원", "三万七千ウォン", "三万七千韩元", "三萬七千韓元"),
    ("사만 오천 원", "四万五千ウォン", "四万五千韩元", "四萬五千韓元"),
    ("만 팔천 원", "一万八千ウォン", "一万八", "一萬八"),
    ("십만 원", "十万ウォン", "十万韩元", "十萬韓元"),
    ("세 개", "三つ", "三根", "三根"),
    ("0분 0초", "0分0秒", "0分0秒", "0分0秒"),
    ("둘 중 누구한테", "どっちに", "冲谁", "衝誰"),
    ("손가락 두 마디", "指の関節二つ", "两节手指", "兩節手指"),
    ("한 번도 안 봤다", "一度も見ていなかった", "一直没看过", "一直沒看過"),
    ("지연과 함께", "二人で", "两人", "兩人"),
    ("메뉴 열한 개", "十一品", "十一道菜", "十一道菜"),
    ("둘이 합쳐서 육만 삼천 원", "合わせて六万三千ウォン", "加起来六万三千韩元", "加起來六萬三千韓元"),
    ("7시", "七時", "七点", "七點"),
)
_DIGITS = "0-9零〇一二两兩三四五六七八九十百千万萬亿億"
def compare(locale, key, source, target):
    col = {"ja": 1, "zh-CN": 2, "zh-TW": 3}[locale]
    names = {row[col]: i for i,row in enumerate(_PAIRS)}
    if col != 1 and key.startswith(("events:arc_y2_twenty_receipt:", "events:arc_y2_twenty_bus:")):
        # Chinese dialogue can repeat the amount without repeating the unit.
        names["十萬" if col == 3 else "十万"] = 5
    def scan(text, mapping, prefix):
        found = []
        def collect(match):
            if re.search(r"[-−＋+]\s*$", text[:match.start()]):
                found.append("sign")
            found.append(mapping[match[0]])
            return " "
        body = "|".join(re.escape(k) for k in sorted(mapping,key=len,reverse=True))
        cleaned = re.sub(rf"(?<![{prefix}])(?:{body})(?![{_DIGITS}])", collect, text)
        return cleaned, found
    korean = {r[0]: i for i, r in enumerate(_PAIRS)}
    korean["일곱 시"] = korean["7시"]
    left, expected = scan(source, korean, "0-9일이삼사오육칠팔구십백천만억")
    right, actual = scan(target, names, _DIGITS)
    errors = [] if expected == actual and 'sign' not in actual else ["repair receipt, time or count mismatch"]
    return left, right, errors
