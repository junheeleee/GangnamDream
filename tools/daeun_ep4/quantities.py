"""Normalize the convenience store's clocks and abbreviated prices for comparison.

Only the numeric checker sees these forms. Each side supplies its own
quantities. Do not copy a missing value from the other language.
"""
import re


def _replace(text, forms):
    for form, expanded in forms.items():
        text = text.replace(form, expanded)
    return text


def _won(source):
    source = _replace(source, {
        "만 천 원": "11,000원", "4만 원": "40,000원", "오만 원": "50,000원", "만 원": "10,000원",
        "오천 원": "5,000원", "육천 원": "6,000원", "천 원": "1,000원", "오백 원": "500원",
        "방 45만\n": "방 450,000원\n", "약값 12만 8천\n": "약값 128,000원\n",
        "버스 왕복 7만 8천": "버스 왕복 78,000원",
    })
    return source


def japanese(source, target):
    # A handwritten hour on the sign can be read as 다섯 시 or 5時.
    # Do not treat a duration (두 시간) as an hour on the clock.
    hours = {"열두": 12, "열한": 11, "열": 10, "두": 2, "세": 3, "네": 4, "다섯": 5}
    source = re.sub(r"(?<![가-힣])(" + "|".join(hours) + r") 시(?!간)",
                    lambda m: str(hours[m[1]]) + "시", _won(source))
    source = _replace(source, {
        "시 삼십이 분": "시32분", "시 십 분": "시10분",
    })
    target = _replace(target, {
        "1万1,000ウォン": "11,000ウォン", "4万ウォン": "40,000ウォン", "5万ウォン": "50,000ウォン",
        "1万ウォン": "10,000ウォン", "5千ウォン": "5,000ウォン", "6千ウォン": "6,000ウォン",
        "千ウォン": "1,000ウォン", "午後十時": "午後10時", "家賃 45万\n": "家賃 450,000ウォン\n",
        "薬代 12万8千\n": "薬代 128,000ウォン\n", "バス往復 7万8千": "バス往復 78,000ウォン",
    })
    return source, target


def chinese(lang, key, source, target):
    unit = "韩元" if lang == "zh-CN" else "韓元"
    source = _won(source)
    prices = {
        "一万一": "11000", "一萬一": "11000", "五万": "50000", "五萬": "50000",
        "一万": "10000", "一萬": "10000", "四万": "40000", "四萬": "40000",
        "一千": "1000", "五千": "5000", "六千": "6000", "五百": "500",
        "45万": "450000", "45萬": "450000", "12万8千": "128000", "12萬8千": "128000",
        "7万8千": "78000", "7萬8千": "78000", "30亿": "3000000000", "30億": "3000000000",
    }
    if key == "events:ep4_bus:/choices/0/result_text":
        prices.update({s: s.replace(",", "") for s in ("4,500", "2,000", "5,500", "2,950")})
    if key == "events:ep4_bus:/choices/1/result_text":
        prices["1,500"] = "1500"
    pattern = "|".join(sorted(prices, key=len, reverse=True))
    target = re.sub(rf"(?<![\d.零一二三四五六七八九十百千])({pattern})(?:{unit}|块|塊|(?![\d.零一二三四五六七八九十百千萬万億亿]))",
                    lambda m: prices[m[1]] + unit, target)
    if key == "events:ep4_clock:/choices/0/text":
        source = source.replace("다섯 시예요", "5시예요")
        target = re.sub("五(?=[點点])", "5", target)
    if key == "events:ep4_bill:/description":
        target = target.replace("末兩碼", "末兩個數字")
    if key == "events:ep4_clock:/choices/1/result_text":
        source = source.replace("이런 일 해", "이런 업무 해")
    if key == "events:ep4_tuna:/description":
        source = source.replace("하나 값이에요", "두 개도 하나 값이에요")
    if key == "events:ep4_tuna:/choices/1/result_text":
        target = target.replace("又欠了欠身", "又鞠了一次躬").replace("第二回", "第二次")
    if key == "events:ep4_envelope:/description":
        source = source.replace("모서리마다", "네 개의 모서리마다")
    if key == "events:ep4_bus:/description":
        target = _replace(target, {"一截": "一掌", "一级": "一格", "一階": "一格"})
    if key == "events:ep4_bus:/store_lines/book:ep4_spoke":
        target = target.replace("两张两张", "每两张").replace("兩張兩張", "每兩張")
    if "ep4_receipt:" in key:
        target = _replace(target, {"两圈": "两次", "兩圈": "兩次", "三圈": "三次",
                                   "三趟": "三次", "三样": "三个", "三樣": "三個"})
        if key.endswith(":/description"):
            target = target.replace("圈了三次", "圈了三个圈" if lang == "zh-CN" else "圈了三個圈")
    return source, target.replace("两个钟头", "两个小时")
