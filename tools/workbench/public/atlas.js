/* MouseSkin 鼠标指针状态图鉴 · Cursor Atlas
 * 零外部依赖 / 零网络请求 / 不依赖 index.html 的任何全局变量。
 * API: window.CURSOR_ATLAS = { states, macStates, dynamicStates, render(mountEl, opts) }
 */
(function (global) {
  'use strict';

  var NS = 'http://www.w3.org/2000/svg';

  function svg(inner, cls) {
    return '<svg class="ca-svg' + (cls ? ' ' + cls : '') + '" viewBox="0 0 64 64" ' +
      'xmlns="' + NS + '" aria-hidden="true" focusable="false">' + inner + '</svg>';
  }

  /* ---------- 可复用 SVG 构件（全部原创路径，viewBox 0 0 64 64） ---------- */
  var ARROW = 'M12 5 L12 46 L21 37 L28 52 L35 49 L28 34 L41 34 Z';
  var SHADOW = ' fill="rgba(43,36,64,.16)"';
  var INK = '#1c1a27';

  function arrowIcon(ghost) {
    var out = '';
    if (ghost) {
      out += '<path d="' + ARROW + '" transform="translate(-5 4)" fill="#c8bdf6" opacity=".45"/>';
    }
    out += '<path d="' + ARROW + '" transform="translate(1.6 2)"' + SHADOW + '/>';
    out += '<path d="' + ARROW + '" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>';
    out += '<path d="M12 13 L12 27" stroke="#ffffff" stroke-width="1" opacity=".7"/>';
    return out;
  }

  function ibeamIcon() {
    return '<rect x="22" y="9" width="20" height="46" fill="none" stroke="#ffffff" stroke-width="5" stroke-linejoin="round"/>' +
      '<path d="M22 10 H42 M32 10 V54 M22 54 H42" fill="none" stroke="' + INK + '" stroke-width="3.4" stroke-linecap="round"/>';
  }

  function crosshairIcon() {
    return '<g stroke="#ffffff" stroke-width="6" stroke-linecap="round">' +
      '<line x1="32" y1="5" x2="32" y2="59"/><line x1="5" y1="32" x2="59" y2="32"/></g>' +
      '<g stroke="' + INK + '" stroke-width="2" stroke-linecap="round">' +
      '<line x1="32" y1="5" x2="32" y2="59"/><line x1="5" y1="32" x2="59" y2="32"/></g>' +
      '<circle cx="32" cy="32" r="9" fill="#ffffff" stroke="' + INK + '" stroke-width="2"/>' +
      '<circle cx="32" cy="32" r="2.2" fill="' + INK + '"/>';
  }

  function handIcon(closed) {
    if (closed) {
      return '<path d="M18 22 C18 18.5 20.5 16 24 16 L41 16 C46 16 50 20 50 25 L50 38 C50 47.5 43 54 33.5 54 L28 54 C20 54 14 48 14 40 L14 28 C14 24.5 15.8 22 18 22 Z" transform="translate(1.5 2)"' + SHADOW + '/>' +
        '<path d="M18 22 C18 18.5 20.5 16 24 16 L41 16 C46 16 50 20 50 25 L50 38 C50 47.5 43 54 33.5 54 L28 54 C20 54 14 48 14 40 L14 28 C14 24.5 15.8 22 18 22 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
        '<path d="M24 17 V26 M32 16 V26 M40 16 V26 M16 34 C20 32 25 33 28 36" fill="none" stroke="' + INK + '" stroke-width="2" stroke-linecap="round"/>';
    }
    return '<path d="M21 9 C21 6.8 22.8 5 25 5 C27.2 5 29 6.8 29 9 L29 24 C30.2 22.7 32.1 22.4 33.5 23.3 C35 22.4 37 22.7 38.1 24.1 C39.7 23.5 41.5 24.2 42.3 25.7 C43.9 25.6 45.3 26.8 45.5 28.5 L45.5 37 C45.5 46.4 39.2 53 30.2 53 L25 53 C19 53 14.8 49 13.8 43.8 L9.2 34.5 C8 32.3 8.9 29.6 11.1 28.4 C13.2 27.2 15.8 28 17 30.1 L21 37 Z" transform="translate(1.5 2)"' + SHADOW + '/>' +
      '<path d="M21 9 C21 6.8 22.8 5 25 5 C27.2 5 29 6.8 29 9 L29 24 C30.2 22.7 32.1 22.4 33.5 23.3 C35 22.4 37 22.7 38.1 24.1 C39.7 23.5 41.5 24.2 42.3 25.7 C43.9 25.6 45.3 26.8 45.5 28.5 L45.5 37 C45.5 46.4 39.2 53 30.2 53 L25 53 C19 53 14.8 49 13.8 43.8 L9.2 34.5 C8 32.3 8.9 29.6 11.1 28.4 C13.2 27.2 15.8 28 17 30.1 L21 37 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
      '<path d="M29 24 V31 M33.5 23.5 V31 M38.2 24.5 V31 M42.3 26 V32" fill="none" stroke="' + INK + '" stroke-width="1.7" stroke-linecap="round"/>';
  }

  function waitRing(cls) {
    var out = '';
    for (var i = 0; i < 12; i++) {
      var a = (i * 30 - 90) * Math.PI / 180;
      var x1 = (32 + Math.cos(a) * 14).toFixed(1);
      var y1 = (32 + Math.sin(a) * 14).toFixed(1);
      var x2 = (32 + Math.cos(a) * 22).toFixed(1);
      var y2 = (32 + Math.sin(a) * 22).toFixed(1);
      var op = (1 - i / 13.2).toFixed(2);
      out += '<line x1="' + x1 + '" y1="' + y1 + '" x2="' + x2 + '" y2="' + y2 +
        '" stroke="#1d8cf8" stroke-width="3.6" stroke-linecap="round" opacity="' + op + '"/>';
    }
    return svg(out, cls || 'ca-svg--spin');
  }

  function busyRingIcon() {
    return svg('<path d="M30 12 A20 20 0 1 0 50 35" fill="none" stroke="#1d8cf8" stroke-width="4" stroke-linecap="round"/>' +
      '<path d="M45 34 L51 36 L48 30 Z" fill="#1d8cf8"/>' +
      '<circle cx="44" cy="45" r="7.5" fill="#ffffff" stroke="#1d8cf8" stroke-width="2.6"/>' +
      '<line x1="49.5" y1="50.5" x2="56" y2="57" stroke="#1d8cf8" stroke-width="3.2" stroke-linecap="round"/>' +
      '<circle cx="32" cy="32" r="4" fill="#d9ecff"/>', 'ca-svg--spin-rev');
  }

  var HRESIZE = 'M6 32 L20 19 V27 H44 V19 L58 32 L44 45 V37 H20 V45 Z';

  function resizeIcon(rot) {
    return svg('<path d="' + HRESIZE + '" transform="translate(1.4 2) rotate(' + rot + ' 32 32)"' + SHADOW + '/>' +
      '<path d="' + HRESIZE + '" transform="rotate(' + rot + ' 32 32)" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>');
  }

  function magnifier(sign, color) {
    var c = color || INK;
    var mark = sign === '+' ?
      '<path d="M20 24 H30 M25 19 V29" stroke="' + c + '" stroke-width="2.6" stroke-linecap="round"/>' :
      '<path d="M20 24 H30" stroke="' + c + '" stroke-width="2.6" stroke-linecap="round"/>';
    return '<circle cx="25" cy="24" r="12" fill="#ffffff" stroke="' + c + '" stroke-width="2.6"/>' +
      mark +
      '<path d="M34 33 L53 52" stroke="' + c + '" stroke-width="5" stroke-linecap="round"/>' +
      '<path d="M34 33 L53 52" stroke="#ffffff" stroke-width="1.4" stroke-linecap="round" opacity=".55"/>';
  }

  /* ---------- Windows 17 态 ---------- */
  var states = [
    {
      id: 'win-normal-select', no: '01', zh: '普通选择', en: 'NORMAL SELECT',
      os: 'windows', category: '选择', skinType: '静态皮肤',
      icon: svg(arrowIcon()), systemFile: 'arrow.cur',
      trigger: '默认桌面指针，悬停于菜单、按钮、文件与空白处进行单击选择',
      macEquivalent: 'macOS 箭头指针（Arrow）',
      skinMapping: '静态皮肤：idle 单图即可覆盖全部指针位置；动态皮肤可用 idle 待机呼吸/眨眼帧替代 arrow.cur'
    },
    {
      id: 'win-link-select', no: '02', zh: '链接选择', en: 'LINK SELECT',
      os: 'windows', category: '选择', skinType: '静态皮肤',
      icon: svg(handIcon(false)), systemFile: 'hand.cur',
      trigger: '悬停于超链接、可点击按钮或手形交互区域时变为食指手型',
      macEquivalent: 'macOS 指向手（Pointing Hand）',
      skinMapping: '静态皮肤：单图覆盖；动态皮肤可用 click 拍打与 roll 翻滚强化点击反馈，悬停本体仍用系统原生 hand.cur'
    },
    {
      id: 'win-text-select', no: '03', zh: '文本选择', en: 'TEXT SELECT',
      os: 'windows', category: '文本', skinType: '系统原生',
      icon: svg(ibeamIcon()), systemFile: 'ibeam.cur',
      trigger: '移入输入框、文档正文或可选文本区域时显示 I 形光束',
      macEquivalent: 'macOS I 光束（I-Beam）',
      skinMapping: '系统原生：文本区建议保留 ibeam.cur 保证精确输入；静态皮肤仅在非文本区显示，动态皮肤点击时叠加 click 帧'
    },
    {
      id: 'win-wait', no: '04', zh: '等待', en: 'WAIT',
      os: 'windows', category: '等待', skinType: '动态皮肤',
      icon: waitRing(), systemFile: 'wait.ani',
      trigger: '系统繁忙、程序加载或阻塞操作时显示的蓝色旋转圆环',
      macEquivalent: 'macOS 旋转沙滩球（Spinning Beachball）',
      skinMapping: '动态皮肤：以 idle 循环帧（6fps，loop）替代 wait.ani；静态皮肤仅能定格，失去等待反馈'
    },
    {
      id: 'win-background', no: '05', zh: '后台工作', en: 'IN BACKGROUND',
      os: 'windows', category: '等待', skinType: '动态皮肤',
      icon: busyRingIcon(), systemFile: 'busy.ani',
      trigger: '后台任务运行但仍允许继续操作时出现（蓝色圆环叠加小放大镜）',
      macEquivalent: 'macOS 小型旋转风火轮 / 菜单栏活动指示',
      skinMapping: '动态皮肤：idle 循环帧 + 系统原生 busy.ani；可用 walk（12fps 循环）表达“仍可操作”的轻量忙碌'
    },
    {
      id: 'win-move', no: '06', zh: '移动', en: 'MOVE',
      os: 'windows', category: '缩放/移动', skinType: '动态皮肤',
      icon: svg('<path d="M32 6 L25 17 H29 V27 H35 V17 H39 Z M58 32 L47 25 V29 H37 V35 H47 V39 Z M32 58 L39 47 H35 V37 H29 V47 H25 Z M6 32 L17 39 V35 H27 V29 H17 V25 Z" transform="translate(1.2 1.6)"' + SHADOW + '/>' +
        '<path d="M32 6 L25 17 H29 V27 H35 V17 H39 Z M58 32 L47 25 V29 H37 V35 H47 V39 Z M32 58 L39 47 H35 V37 H29 V47 H25 Z M6 32 L17 39 V35 H27 V29 H17 V25 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2" stroke-linejoin="round"/>'),
      systemFile: 'move.cur',
      trigger: '悬停于可拖拽窗口标题栏或可移动对象上时显示四向十字箭头',
      macEquivalent: 'macOS 移动箭头 / 抓取手（Grab）',
      skinMapping: '动态皮肤：walk（12fps 循环）跟随移动、run（16fps 循环）快速移动；缺帧回退 walk → idle'
    },
    {
      id: 'win-sizehor', no: '07', zh: '水平缩放', en: 'HORIZONTAL RESIZE',
      os: 'windows', category: '缩放/移动', skinType: '静态皮肤',
      icon: resizeIcon(0), systemFile: 'sizehor.cur',
      trigger: '悬停于窗口左右边框或水平分割条上时显示左右双箭头',
      macEquivalent: 'macOS 左右双向调整箭头（Resize Left-Right）',
      skinMapping: '静态皮肤：单图覆盖水平边框；动态皮肤拖动时可切 drag（8fps 循环）跟随'
    },
    {
      id: 'win-sizever', no: '08', zh: '垂直缩放', en: 'VERTICAL RESIZE',
      os: 'windows', category: '缩放/移动', skinType: '静态皮肤',
      icon: resizeIcon(90), systemFile: 'sizever.cur',
      trigger: '悬停于窗口上下边框或垂直分割条上时显示上下双箭头',
      macEquivalent: 'macOS 上下双向调整箭头（Resize Up-Down）',
      skinMapping: '静态皮肤：单图覆盖垂直边框；动态皮肤拖动时可切 drag（8fps 循环）跟随'
    },
    {
      id: 'win-sizenwse', no: '09', zh: '对角缩放 1', en: 'DIAGONAL RESIZE 1',
      os: 'windows', category: '缩放/移动', skinType: '静态皮肤',
      icon: resizeIcon(45), systemFile: 'sizenwse.cur',
      trigger: '悬停于窗口左上或右下角，沿左上—右下对角线调整尺寸',
      macEquivalent: 'macOS 斜向调整箭头（Resize Diagonal / NW-SE）',
      skinMapping: '静态皮肤：单图覆盖；动态皮肤按住拖拽时映射 drag 循环帧'
    },
    {
      id: 'win-sizenesw', no: '10', zh: '对角缩放 2', en: 'DIAGONAL RESIZE 2',
      os: 'windows', category: '缩放/移动', skinType: '静态皮肤',
      icon: resizeIcon(-45), systemFile: 'sizenesw.cur',
      trigger: '悬停于窗口右上或左下角，沿右上—左下对角线调整尺寸',
      macEquivalent: 'macOS 斜向调整箭头（Resize Diagonal / NE-SW）',
      skinMapping: '静态皮肤：单图覆盖；动态皮肤按住拖拽时映射 drag 循环帧'
    },
    {
      id: 'win-no', no: '11', zh: '禁止', en: 'NOT ALLOWED',
      os: 'windows', category: '辅助', skinType: '系统原生',
      icon: svg('<circle cx="32" cy="32" r="21" fill="#ffffff" stroke="#e0393e" stroke-width="5"/>' +
        '<line x1="17.5" y1="17.5" x2="46.5" y2="46.5" stroke="#e0393e" stroke-width="5" stroke-linecap="round"/>'),
      systemFile: 'no.cur',
      trigger: '拖放目标不合法、操作被权限阻止或禁用控件上时显示红圈斜杠',
      macEquivalent: 'macOS 禁止符号（Not Allowed / Operation Not Allowed）',
      skinMapping: '系统原生：建议保留 no.cur 以准确传达禁用语义；静态皮肤单图覆盖，动态皮肤可加 click 轻微抖动'
    },
    {
      id: 'win-cross', no: '12', zh: '精确选择', en: 'PRECISION SELECT',
      os: 'windows', category: '选择', skinType: '静态皮肤',
      icon: svg(crosshairIcon()), systemFile: 'cross.cur',
      trigger: '绘图、截图框选、取色器或精确对齐定位时显示十字准星',
      macEquivalent: 'macOS 十字准星（Crosshair）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤按下时播放 click 拍打帧提示落点'
    },
    {
      id: 'win-help', no: '13', zh: '帮助选择', en: 'HELP SELECT',
      os: 'windows', category: '辅助', skinType: '静态皮肤',
      icon: svg('<g transform="translate(-4 -5) scale(.72)">' + arrowIcon() + '</g>' +
        '<path d="M40 28 C40 23.2 43.8 20 48 20 C52.2 20 55.5 22.6 55.5 26.2 C55.5 29.2 52.8 30.8 50.2 32.6 C48.6 33.8 48 35.1 48 37.2" fill="none" stroke="#ffffff" stroke-width="6" stroke-linecap="round"/>' +
        '<path d="M40 28 C40 23.2 43.8 20 48 20 C52.2 20 55.5 22.6 55.5 26.2 C55.5 29.2 52.8 30.8 50.2 32.6 C48.6 33.8 48 35.1 48 37.2" fill="none" stroke="' + INK + '" stroke-width="2.8" stroke-linecap="round"/>' +
        '<circle cx="48" cy="43.5" r="2.5" fill="' + INK + '"/>'),
      systemFile: 'help.cur',
      trigger: '按 Shift+F1 或点击「这是什么？」帮助按钮后，用于点选控件查看说明',
      macEquivalent: 'macOS 帮助指针（Help Cursor，问号手/箭头）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤可在 nap 打盹态展示询问提示，点击后回 click'
    },
    {
      id: 'win-pen', no: '14', zh: '手写 / 钢笔', en: 'PEN',
      os: 'windows', category: '笔工具', skinType: '静态皮肤',
      icon: svg('<path d="M12 54 L34 11 L51 28 Z" transform="translate(1.4 2)"' + SHADOW + '/>' +
        '<path d="M12 54 L34 11 L51 28 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
        '<path d="M12 54 L31 30" stroke="' + INK + '" stroke-width="1.8" stroke-linecap="round"/>' +
        '<circle cx="31" cy="29" r="2.6" fill="#7c63e8"/>' +
        '<path d="M38 17 L45 24" stroke="#7c63e8" stroke-width="2" stroke-linecap="round"/>'),
      systemFile: 'pen.cur',
      trigger: '触控笔、手写板或 Windows Ink 书写区域中指示落笔与笔尖位置',
      macEquivalent: 'macOS 钢笔 / 铅笔尖（Pencil / Ink）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤落笔时可选 click 拍打帧，笔压轨迹交系统原生 pen.cur'
    },
    {
      id: 'win-pin', no: '15', zh: '位置选择', en: 'LOCATION SELECT',
      os: 'windows', category: '选择', skinType: '静态皮肤',
      icon: svg('<path d="M32 7 C20.5 7 13 14.5 13 25 C13 36.5 32 53 32 53 C32 53 51 36.5 51 25 C51 14.5 43.5 7 32 7 Z" transform="translate(1.4 1.8)"' + SHADOW + '/>' +
        '<path d="M32 7 C20.5 7 13 14.5 13 25 C13 36.5 32 53 32 53 C32 53 51 36.5 51 25 C51 14.5 43.5 7 32 7 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
        '<circle cx="32" cy="25" r="6.5" fill="#7c63e8" stroke="' + INK + '" stroke-width="1.6"/>' +
        '<circle cx="32" cy="25" r="2.2" fill="#ffffff"/>'),
      systemFile: 'pin.cur',
      trigger: '地图定位、目标点选取或需要标记固定位置的操作中提示精确落点',
      macEquivalent: 'macOS 定位图钉 / 交叉定位点（Pin / Location）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤可用 idle 循环高亮中心点，落点播放 click 帧'
    },
    {
      id: 'win-people', no: '16', zh: '人员选择', en: 'PEOPLE SELECT',
      os: 'windows', category: '辅助', skinType: '静态皮肤',
      icon: svg('<circle cx="32" cy="15" r="7.5" transform="translate(1.4 1.8)"' + SHADOW + '/>' +
        '<path d="M32 25 C24 25 20 30 19 37 L14 54 H50 L45 37 C44 30 40 25 32 25 Z" transform="translate(1.4 1.8)"' + SHADOW + '/>' +
        '<circle cx="32" cy="15" r="7.5" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2"/>' +
        '<path d="M32 25 C24 25 20 30 19 37 L14 54 H50 L45 37 C44 30 40 25 32 25 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
        '<path d="M25 36 C28 38 36 38 39 36" fill="none" stroke="#f490b8" stroke-width="2" stroke-linecap="round"/>'),
      systemFile: 'person.cur',
      trigger: '联系人列表、团队成员选择或协作共享界面中用于点选人物',
      macEquivalent: 'macOS 人员指针（People / Contact）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤可用 idle 轻微摆动，选中时播放 click'
    },
    {
      id: 'win-up-arrow', no: '17', zh: '备用选择', en: 'ALTERNATE SELECT',
      os: 'windows', category: '选择', skinType: '静态皮肤',
      icon: svg('<path d="M32 6 L49 25 H39 V55 H25 V25 H15 Z" transform="translate(1.6 2)"' + SHADOW + '/>' +
        '<path d="M32 6 L49 25 H39 V55 H25 V25 H15 Z" fill="#ffffff" stroke="' + INK + '" stroke-width="2.2" stroke-linejoin="round"/>' +
        '<path d="M32 30 V49" stroke="#f490b8" stroke-width="2" stroke-linecap="round"/>'),
      systemFile: 'up_arrow.cur',
      trigger: '备用箭头指针，常见于旧版应用、文本编辑辅助或自定义光标方案',
      macEquivalent: 'macOS 向上箭头（Alternate / Up Arrow）',
      skinMapping: '静态皮肤：idle 单图覆盖即可；动态皮肤推荐用向上箭头风格的 idle + click 拍打组合'
    }
  ];

  /* ---------- macOS 补充状态（10 项） ---------- */
  var macStates = [
    {
      id: 'mac-grab', no: 'M01', zh: '抓取手', en: 'GRAB / OPEN HAND',
      os: 'macos', category: '拖拽', skinType: '静态皮肤',
      icon: svg(handIcon(false) +
        '<path d="M21 37 L14 28" stroke="#7c63e8" stroke-width="1.6" opacity=".5"/>'),
      systemFile: 'openhand.cur',
      trigger: '悬停于可滚动画布或可拖拽区域，提示可按住拖动内容',
      macEquivalent: 'macOS 系统原生「张开手」（NSCursor openHandCursor）',
      skinMapping: '静态皮肤：单图覆盖抓取提示；动态皮肤映射到 drag 前态（idle/walk 过渡）'
    },
    {
      id: 'mac-grabbing', no: 'M02', zh: '抓取中', en: 'GRABBING / CLOSED HAND',
      os: 'macos', category: '拖拽', skinType: '动态皮肤',
      icon: svg(handIcon(true)),
      systemFile: 'closedhand.cur',
      trigger: '按住鼠标拖动画布、地图或滚动视图时显示握紧的手',
      macEquivalent: 'macOS 系统原生「握紧手」（NSCursor closedHandCursor）',
      skinMapping: '动态皮肤：drag（8fps 循环）跟随拖动；缺帧回退 idle，拖拽物体应先于指针反馈'
    },
    {
      id: 'mac-beachball', no: 'M03', zh: '旋转沙滩球', en: 'WAIT / BEACHBALL',
      os: 'macos', category: '等待', skinType: '动态皮肤',
      icon: svg((function () {
        var cols = ['#f2484b', '#f79a3e', '#f7d547', '#59c26b', '#39a7f5', '#9b6cf0'];
        var out = '';
        for (var i = 0; i < 6; i++) {
          var a1 = (i * 60 - 90) * Math.PI / 180;
          var a2 = ((i + 1) * 60 - 90) * Math.PI / 180;
          var x1 = (32 + Math.cos(a1) * 21).toFixed(1), y1 = (32 + Math.sin(a1) * 21).toFixed(1);
          var x2 = (32 + Math.cos(a2) * 21).toFixed(1), y2 = (32 + Math.sin(a2) * 21).toFixed(1);
          out += '<path d="M32 32 L' + x1 + ' ' + y1 + ' A21 21 0 0 1 ' + x2 + ' ' + y2 + ' Z" fill="' + cols[i] + '" opacity="' + (1 - i * 0.1).toFixed(2) + '"/>';
        }
        return out + '<circle cx="32" cy="32" r="21" fill="none" stroke="#ffffff" stroke-width="2.4"/>' +
          '<circle cx="32" cy="32" r="21" fill="none" stroke="' + INK + '" stroke-width="1.2" opacity=".45"/>' +
          '<circle cx="25" cy="23" r="3.2" fill="#ffffff" opacity=".55"/>';
      })(), 'ca-svg--spin'),
      systemFile: 'beachball.ani',
      trigger: 'macOS 应用长时间阻塞、等待磁盘或网络响应时旋转的彩色球',
      macEquivalent: 'macOS 系统原生「旋转沙滩球」',
      skinMapping: '动态皮肤：idle 循环帧（6fps）替代旋转球；若需多帧顺滑旋转建议单独提高 idle 帧数'
    },
    {
      id: 'mac-copy', no: 'M04', zh: '复制副本', en: 'COPY',
      os: 'macos', category: '拖拽', skinType: '静态皮肤',
      icon: svg('<g transform="translate(-3 -3) scale(.76)">' + arrowIcon() + '</g>' +
        '<circle cx="45" cy="45" r="12" fill="#ffffff" stroke="#7c63e8" stroke-width="2.4"/>' +
        '<path d="M45 39 V51 M39 45 H51" stroke="#7c63e8" stroke-width="3" stroke-linecap="round"/>'),
      systemFile: 'copy.cur',
      trigger: '按住 Option 键拖拽文件时出现加号徽标，表示复制而非移动',
      macEquivalent: 'macOS 系统原生「复制指针」（含 + 徽标）',
      skinMapping: '静态皮肤：单图覆盖 + 号徽标；动态皮肤拖动中可映射 drag 循环帧'
    },
    {
      id: 'mac-zoom-in', no: 'M05', zh: '缩放放大', en: 'ZOOM IN',
      os: 'macos', category: '缩放/移动', skinType: '静态皮肤',
      icon: svg(magnifier('+', INK)),
      systemFile: 'zoom-in.cur',
      trigger: '辅助功能缩放、放大镜或地图放大工具激活时显示带加号的放大镜',
      macEquivalent: 'macOS 缩放指针（Zoom In，含 +）',
      skinMapping: '静态皮肤：单图覆盖；动态皮肤点击放大时叠加 click 拍打帧'
    },
    {
      id: 'mac-zoom-out', no: 'M06', zh: '缩放缩小', en: 'ZOOM OUT',
      os: 'macos', category: '缩放/移动', skinType: '静态皮肤',
      icon: svg(magnifier('-', INK)),
      systemFile: 'zoom-out.cur',
      trigger: '辅助功能缩放或按住相应修饰键缩小时显示带减号的放大镜',
      macEquivalent: 'macOS 缩放指针（Zoom Out，含 −）',
      skinMapping: '静态皮肤：单图覆盖；动态皮肤点击缩小时叠加 click 拍打帧'
    },
    {
      id: 'mac-ibeam', no: 'M07', zh: '文本 I 光束', en: 'TEXT / I-BEAM',
      os: 'macos', category: '文本', skinType: '系统原生',
      icon: svg(ibeamIcon()), systemFile: 'ibeam.cur',
      trigger: '移入文本域、代码编辑器或可选取文字时出现竖直光束',
      macEquivalent: 'macOS 系统原生 I-Beam（NSCursor IBeamCursor）',
      skinMapping: '系统原生：为保证输入精度建议保留系统指针；静态皮肤仅覆盖非文本区'
    },
    {
      id: 'mac-crosshair', no: 'M08', zh: '十字准星', en: 'CROSSHAIR',
      os: 'macos', category: '选择', skinType: '静态皮肤',
      icon: svg(crosshairIcon()), systemFile: 'crosshair.cur',
      trigger: '截图工具、取色器、设计对齐与精确选点时显示十字准星',
      macEquivalent: 'macOS 系统原生 Crosshair（NSCursor crosshairCursor）',
      skinMapping: '静态皮肤：idle 单图覆盖；动态皮肤落点播放 click 反馈'
    },
    {
      id: 'mac-hidden', no: 'M09', zh: '隐藏指针', en: 'HIDDEN / INVISIBLE',
      os: 'macos', category: '辅助', skinType: '系统原生',
      icon: svg('<circle cx="32" cy="32" r="21" fill="#f8f5ff" stroke="#c4b9e8" stroke-width="2" stroke-dasharray="4 4"/>' +
        '<path d="M17 47 L47 17" stroke="#f490b8" stroke-width="3" stroke-linecap="round"/>' +
        '<path d="M21 27 C25 21 29 19 32 19 C38 19 43 24 46 32 C43 40 38 45 32 45 C28 45 24 43 21 39" fill="none" stroke="#8f86ad" stroke-width="2.2" stroke-linecap="round"/>' +
        '<circle cx="32" cy="32" r="4" fill="none" stroke="#8f86ad" stroke-width="2.2"/>'),
      systemFile: '(none / 透明 1×1)',
      trigger: '全屏播放、游戏或自定义光标隐藏时指针不可见；此处用虚线占位示意',
      macEquivalent: 'macOS NSCursor.hide / 自动隐藏指针',
      skinMapping: '系统原生：应真正隐藏指针而非绘制透明图；动态皮肤进入 nap 或全屏时可配合隐藏策略'
    },
    {
      id: 'mac-drop', no: 'M10', zh: '拖拽放置', en: 'DROP TARGET',
      os: 'macos', category: '拖拽', skinType: '动态皮肤',
      icon: svg('<g transform="translate(-3 -3) scale(.75)">' + arrowIcon() + '</g>' +
        '<rect x="34" y="34" width="22" height="22" rx="5" fill="#ffffff" stroke="#7c63e8" stroke-width="2.4"/>' +
        '<path d="M40 45 H50 M45 40 V50" stroke="#f490b8" stroke-width="2.6" stroke-linecap="round"/>'),
      systemFile: 'drop.cur',
      trigger: '拖拽文件到目标文件夹、Dock 或可接收拖放的控件上显示目标徽标',
      macEquivalent: 'macOS 拖放目标高亮（Drag Destination）',
      skinMapping: '动态皮肤：drag 循环帧 + 目标高亮；松手时单次播放 click 拍打帧'
    }
  ];

  /* ---------- 动态指针效果补充（8 项，覆盖 7 个 MouseSkin 动画键） ---------- */
  var dynamicStates = [
    {
      id: 'dyn-wait-spin', no: 'D01', zh: '等待旋转', en: 'WAIT SPIN',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'idle', fps: 6, loop: true,
      icon: waitRing(), systemFile: 'wait.ani / idle/00..N.png',
      trigger: '程序加载、系统繁忙时持续旋转；由 MouseSkin 的 idle 循环帧接管',
      macEquivalent: 'macOS 旋转沙滩球',
      skinMapping: '动态皮肤：idle（6fps，loop）作为循环基底，替代 wait.ani；静态皮肤无法表现旋转过程'
    },
    {
      id: 'dyn-busy-bg', no: 'D02', zh: '后台忙碌', en: 'IN BACKGROUND',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'idle', fps: 6, loop: true,
      icon: busyRingIcon(), systemFile: 'busy.ani / idle/00..N.png',
      trigger: '后台同步或索引时轻快循环，用户仍可继续操作其他窗口',
      macEquivalent: 'macOS 菜单栏活动指示器',
      skinMapping: '动态皮肤：idle（6fps，loop）循环或 walk 轻量律动 + 系统原生 busy.ani'
    },
    {
      id: 'dyn-click-tap', no: 'D03', zh: '点击拍打反馈', en: 'CLICK TAP',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'click', fps: 18, loop: false,
      icon: svg('<g transform="translate(-3 1) scale(.8)">' + arrowIcon() + '</g>' +
        '<circle cx="44" cy="44" r="10" fill="none" stroke="#f490b8" stroke-width="2.4" opacity=".85"/>' +
        '<g stroke="#f59b3c" stroke-width="2.6" stroke-linecap="round">' +
        '<line x1="44" y1="24" x2="44" y2="29"/><line x1="55" y1="33" x2="51" y2="36"/>' +
        '<line x1="55" y1="53" x2="50" y2="50"/><line x1="35" y1="55" x2="37" y2="50"/></g>'),
      systemFile: 'click/00..N.png',
      trigger: '按下鼠标左键的瞬间按帧进度单次播放，可叠加星火粒子与 click 音效',
      macEquivalent: 'macOS 点击无位移反馈（系统不替换指针）',
      skinMapping: '动态皮肤：click（18fps，单次不循环）覆盖 01/02/12/17 等选择态的按下反馈'
    },
    {
      id: 'dyn-roll', no: 'D04', zh: '双击翻滚', en: 'DOUBLE-CLICK ROLL',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'roll', fps: 14, loop: false,
      icon: svg('<g transform="translate(-7 2) scale(.68)">' + arrowIcon(true) + '</g>' +
        '<path d="M52 26 A14 14 0 1 1 36 46" fill="none" stroke="#f6a723" stroke-width="3" stroke-linecap="round"/>' +
        '<path d="M32 48 L36 47 L34 42 Z" fill="#f6a723"/>' +
        '<circle cx="53" cy="18" r="2.4" fill="#f490b8"/><circle cx="20" cy="51" r="2" fill="#7c63e8"/>'),
      systemFile: 'roll/00..N.png',
      trigger: '双击鼠标时按帧进度单次播放翻滚动画，可叠加爱心粒子与 roll 音效',
      macEquivalent: 'macOS 双击无指针翻滚（依靠应用自身动效）',
      skinMapping: '动态皮肤：roll（14fps，单次不循环）覆盖 02 链接选择 / 17 备用选择的双击彩蛋'
    },
    {
      id: 'dyn-walk', no: 'D05', zh: '行走跟随', en: 'WALK FOLLOW',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'walk', fps: 12, loop: true,
      icon: svg('<g transform="translate(3 1) scale(.82)">' + arrowIcon(true) + '</g>' +
        '<path d="M9 44 H21 M6 51 H17" stroke="#7c63e8" stroke-width="2.4" stroke-linecap="round" opacity=".65"/>' +
        '<path d="M18 14 Q24 9 30 14" fill="none" stroke="#f490b8" stroke-width="2" stroke-linecap="round"/>'),
      systemFile: 'walk/00..N.png',
      trigger: '常规移动鼠标时跟随循环播放（小步起伏/摇尾），无 walk 帧则回退 idle',
      macEquivalent: 'macOS 无对应动画，系统指针为静态位图',
      skinMapping: '动态皮肤：walk（12fps，loop）对应 06 移动与 07~10 缩放中的缓慢调整'
    },
    {
      id: 'dyn-run', no: 'D06', zh: '奔跑跟随', en: 'RUN FOLLOW',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'run', fps: 16, loop: true,
      icon: svg('<path d="M6 22 H21 M4 31 H18 M7 40 H20" stroke="#7c63e8" stroke-width="2.6" stroke-linecap="round" opacity=".7"/>' +
        '<g transform="translate(4 1) scale(.8)">' + arrowIcon(true) + '</g>' +
        '<path d="M48 53 L53 53 M50 57 L56 57" stroke="#f59b3c" stroke-width="2.4" stroke-linecap="round"/>'),
      systemFile: 'run/00..N.png',
      trigger: '快速甩动鼠标时播放；缺省自动回退 walk → idle',
      macEquivalent: 'macOS 无对应动画',
      skinMapping: '动态皮肤：run（16fps，loop）对应 06 移动高速态；与 walk 形成速度分层'
    },
    {
      id: 'dyn-nap', no: 'D07', zh: '静止打盹 Zzz', en: 'NAP / ZZZ',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'nap', fps: 3, loop: true,
      icon: svg('<g transform="translate(-2 4) scale(.72)">' + arrowIcon() + '</g>' +
        '<path d="M37 20 H50 L37 33 H50" fill="none" stroke="#7c63e8" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>' +
        '<path d="M45 8 H53 L45 16 H53" fill="none" stroke="#f490b8" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>' +
        '<circle cx="56" cy="34" r="2" fill="#b9a9f2"/>'),
      systemFile: 'nap/00..N.png',
      trigger: '鼠标长时间不动（约 9 秒）后循环播放打盹与 Zzz；缺省回退 idle',
      macEquivalent: 'macOS 无对应动画',
      skinMapping: '动态皮肤：nap（3fps，loop）对应 04 等待 / 13 帮助选择的闲置态，与 idle 形成静动对比'
    },
    {
      id: 'dyn-drag', no: 'D08', zh: '拖拽跟随', en: 'DRAG FOLLOW',
      os: 'dynamic', category: '动态效果', skinType: '动态皮肤',
      animKey: 'drag', fps: 8, loop: true,
      icon: svg('<g transform="translate(-5 0) scale(.82)">' + handIcon(true) + '</g>' +
        '<path d="M9 50 Q21 56 33 51" fill="none" stroke="#2dd4bf" stroke-width="2.4" stroke-dasharray="3 4" stroke-linecap="round"/>' +
        '<circle cx="51" cy="17" r="5" fill="none" stroke="#2dd4bf" stroke-width="2" stroke-dasharray="2 2"/>'),
      systemFile: 'drag/00..N.png',
      trigger: '按住鼠标拖动窗口、文件或缩放边框时循环播放；缺省回退 idle',
      macEquivalent: 'macOS 抓取中握紧手（Closed Hand）',
      skinMapping: '动态皮肤：drag（8fps，loop）覆盖 06 移动、07~10 缩放及 macOS M02/M04/M10 拖拽态'
    }
  ];

  /* ---------- MouseSkin 7 个动画状态对照表 ---------- */
  var ANIM_TABLE = [
    { key: 'idle', label: '待机', fps: 6, loop: true, required: true, color: '#8b74f0',
      states: '01 普通选择、04 等待、05 后台工作、12 精确选择、13 帮助选择、14 钢笔、15 位置选择、16 人员选择、17 备用选择',
      note: '静止站立时循环播放（呼吸、眨眼、摇尾）；其余状态缺帧时均回退到它' },
    { key: 'walk', label: '行走', fps: 12, loop: true, required: false, color: '#38bdf8',
      states: '06 移动（常速）、07~10 缩放（缓慢调整）、macOS M01 抓取手',
      note: '鼠标移动时跟随播放；没有 walk 帧时回退到 idle' },
    { key: 'run', label: '奔跑', fps: 16, loop: true, required: false, color: '#34d399',
      states: '06 移动（快速甩动）',
      note: '快速移动时播放；缺省自动回退到 walk → idle' },
    { key: 'click', label: '点击拍打', fps: 18, loop: false, required: false, color: '#f490b8',
      states: '02 链接选择（按下）、11 禁止（拒绝反馈）、12 精确选择（落点）、17 备用选择、macOS M10 拖拽放置（松手）',
      note: '按下鼠标时按帧进度单次播放（拍击，可叠加星火粒子与点击音效）' },
    { key: 'roll', label: '双击翻滚', fps: 14, loop: false, required: false, color: '#f6a723',
      states: '02 链接选择（双击）、17 备用选择（双击彩蛋）',
      note: '双击鼠标时按帧进度单次播放（翻滚，可叠加爱心粒子与翻滚音效）' },
    { key: 'nap', label: '打盹', fps: 3, loop: true, required: false, color: '#a78bfa',
      states: '04 等待（长时静置）、13 帮助选择（闲置提示）',
      note: '长时间不动（约 9 秒）后循环播放；缺省回退到 idle' },
    { key: 'drag', label: '拖拽', fps: 8, loop: true, required: false, color: '#2dd4bf',
      states: '06 移动（拖动窗口）、07~10 缩放（拖拽边框）、macOS M02 抓取中 / M04 复制副本 / M10 拖拽放置',
      note: '按住鼠标拖动时播放；缺省回退到 idle' }
  ];

  /* ---------- 每个图鉴状态对应的默认 MouseSkin 动画键 ---------- */
  var DEFAULT_ANIM = {
    'win-normal-select': 'idle', 'win-link-select': 'click', 'win-text-select': 'idle',
    'win-wait': 'nap', 'win-background': 'drag', 'win-move': 'walk',
    'win-sizehor': 'run', 'win-sizever': 'run', 'win-sizenwse': 'run', 'win-sizenesw': 'run',
    'win-no': 'roll', 'win-cross': 'click', 'win-help': 'nap', 'win-pen': 'drag',
    'win-pin': 'click', 'win-people': 'walk', 'win-up-arrow': 'idle',
    'mac-grab': 'drag', 'mac-grabbing': 'drag', 'mac-beachball': 'nap', 'mac-copy': 'click',
    'mac-zoom-in': 'run', 'mac-zoom-out': 'run', 'mac-ibeam': 'idle', 'mac-crosshair': 'click',
    'mac-hidden': 'nap', 'mac-drop': 'drag'
  };
  var ANIM_KEYS = ['idle', 'walk', 'run', 'click', 'roll', 'nap', 'drag'];
  var ALL_STATES = states.concat(macStates, dynamicStates);
  ALL_STATES.forEach(function (it) {
    if (!it.animKey) it.animKey = DEFAULT_ANIM[it.id] || 'idle';
  });

  function esc(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
  }

  function normalizePacks(packs) {
    if (!Array.isArray(packs)) return [];
    return packs.map(function (p) {
      if (typeof p === 'string') return p;
      if (p && typeof p === 'object') return String(p.name || p.slug || p.title || '');
      return '';
    }).filter(Boolean);
  }

  var GROUPS = [
    { key: 'all', label: '全部' },
    { key: 'windows', label: 'Windows 17 态' },
    { key: 'macos', label: 'macOS 补充' },
    { key: 'dynamic', label: '动态效果' }
  ];

  function modeLabel(item) {
    if (item.skinType === '系统原生') return { text: '系统原生 · 静态', cls: 'is-native' };
    if (item.skinType === '动态皮肤') return { text: '动态皮肤', cls: 'is-dyn' };
    return { text: '静态皮肤', cls: '' };
  }

  function renderDetail(item, packs) {
    var mode = modeLabel(item);
    var chips = '<span class="ca-chip">' + esc(item.category) + '</span>' +
      '<span class="ca-chip ' + (item.skinType === '动态皮肤' ? 'c-dynamic' : item.skinType === '系统原生' ? 'c-native' : 'c-static') + '">' +
      esc(item.skinType) + '</span>' +
      (item.animKey ? '<span class="ca-chip">' + esc(item.animKey) + ' · ' + esc(item.fps) + 'fps · ' + (item.loop ? '循环' : '单次') + '</span>' : '');
    var keyBox = '';
    if (item.animKey) {
      keyBox = '<div class="ca-detail-key">对应 MouseSkin 动画键：<code>' + esc(item.animKey) + '</code>' +
        '（<code>' + esc(item.fps) + 'fps</code>，' + (item.loop ? '循环播放' : '按帧进度单次播放') +
        '；缺省回退 <code>' + (item.animKey === 'idle' ? '—' : 'idle') + '</code>）</div>';
    }
    var packBox = packs.length ?
      '<div class="ca-packs-note">当前素材包：<b>' + esc(packs.join('、')) +
      '</b>。建议按上述动画键补齐对应帧；未提供的状态将按 <code>run → walk → idle</code> 回退。</div>' : '';
    return '<div class="ca-detail-head">' +
        '<span class="ca-detail-kicker">STATE ' + esc(item.no) + ' / ' + esc(item.os.toUpperCase()) + '</span>' +
        '<span class="ca-detail-mode ' + mode.cls + '">' + esc(mode.text) + '</span>' +
      '</div>' +
      '<div class="ca-detail-hero"><div class="ca-mini">' + item.icon + '</div>' +
        '<div><h3>' + esc(item.zh) + '</h3><p>' + esc(item.en) + '</p></div></div>' +
      '<dl class="ca-dl">' +
        '<div class="ca-dl-row"><dt>编号 / 分类</dt><dd>' + esc(item.no) + ' · ' + chips + '</dd></div>' +
        '<div class="ca-dl-row"><dt>系统指针文件</dt><dd><code>' + esc(item.systemFile) + '</code></dd></div>' +
        '<div class="ca-dl-row"><dt>触发场景</dt><dd>' + esc(item.trigger) + '</dd></div>' +
        '<div class="ca-dl-row"><dt>macOS 对应</dt><dd>' + esc(item.macEquivalent) + '</dd></div>' +
        '<div class="ca-dl-row"><dt>MouseSkin 映射建议</dt><dd>' + esc(item.skinMapping) + '</dd></div>' +
      '</dl>' + keyBox + packBox;
  }

  function renderMapping() {
    var rows = ANIM_TABLE.map(function (r) {
      return '<tr><td><code>' + esc(r.key) + '</code></td>' +
        '<td><b>' + esc(r.label) + '</b>' + (r.required ? ' <span class="ca-chip">必填</span>' : '') + '</td>' +
        '<td>' + esc(r.fps) + ' fps</td>' +
        '<td>' + (r.loop ? '循环' : '单次') + '</td>' +
        '<td>' + esc(r.states) + '</td>' +
        '<td>' + esc(r.note) + '</td></tr>';
    }).join('');
    return '<section class="ca-mapping" aria-label="MouseSkin 动画映射">' +
      '<div class="ca-mapping-head"><span class="ca-n">↗</span><h2>MouseSkin 动画映射</h2>' +
        '<span>7 个动画状态 × 系统 17 种指针</span></div>' +
      '<p class="ca-mapping-sub">工作台素材包通过 <code>packs/&lt;slug&gt;/manifest.json</code> 描述 7 个动画键，' +
        '指针状态由运行时的移动速度、按键、拖拽与静置时长映射到对应帧序列。</p>' +
      '<div class="ca-table-wrap"><table class="ca-table"><thead><tr>' +
        '<th>动画键</th><th>中文名</th><th>帧率</th><th>播放</th><th>对应系统指针状态</th><th>说明</th>' +
      '</tr></thead><tbody>' + rows + '</tbody></table></div>' +
      '<div class="ca-compare">' +
        '<div class="ca-compare-box static"><h4>静态皮肤 · 单图覆盖</h4>' +
          '<p>仅需一个 <code>idle</code> 位图，即可替换常规指针（01 普通选择等），所有状态共用同一张图。' +
          '优点：制作成本最低、切换零延迟；限制：等待、移动、点击与拖拽均无法体现动作，文本/禁用等系统语义态建议保留原生指针。</p></div>' +
        '<div class="ca-compare-box dynamic"><h4>动态皮肤 · 分状态多帧</h4>' +
          '<p>按 <code>idle / walk / run / click / roll / nap / drag</code> 分别提供多帧序列（每键最多 60 帧）。' +
          '运行速度越快越倾向 walk → run，按下触发 click 单次，双击触发 roll 单次，静置约 9 秒进入 nap，按住拖动进入 drag；缺帧按 <code>run → walk → idle</code> 回退。</p></div>' +
      '</div>' +
      '<p class="ca-foot">图鉴共收录 <code>' + states.length + '</code> 种 Windows 系统状态、<code>' + macStates.length +
        '</code> 种 macOS 补充状态与 <code>' + dynamicStates.length + '</code> 种动态效果 · 全部图标为原创内联 SVG</p>' +
    '</section>';
  }

  function render(mountEl, opts) {
    if (!mountEl || typeof mountEl.replaceChildren !== 'function' && typeof mountEl.appendChild !== 'function') return;
    opts = opts || {};
    var packs = normalizePacks(opts.packs);
    var all = states.concat(macStates, dynamicStates);
    var byId = {};
    all.forEach(function (it) { byId[it.id] = it; });

    var activeGroup = 'all';
    var query = '';
    var selectedId = states[0].id;

    var root = document.createElement('div');
    root.className = 'ca-root';
    root.innerHTML =
      '<section class="ca-hero">' +
        '<div class="ca-hero-top">' +
          '<h2 class="ca-title"><span class="ca-mark">' +
            '<svg viewBox="0 0 64 64" xmlns="' + NS + '" aria-hidden="true">' +
              '<path d="M12 5 L12 46 L21 37 L28 52 L35 49 L28 34 L41 34 Z" fill="#fff" stroke="#3a2d78" stroke-width="3" stroke-linejoin="round"/>' +
            '</svg></span>鼠标指针状态图鉴 · Cursor Atlas</h2>' +
          '<div class="ca-stats" data-ca-stats>共 <b>' + all.length + '</b> 种状态</div>' +
        '</div>' +
        '<p class="ca-intro">收录 Windows 17 种经典指针状态、macOS 补充指针与 MouseSkin 动态效果。' +
          '点击任意卡片查看系统文件、触发场景及 <code>静态皮肤 / 动态皮肤</code> 映射建议，' +
          '所有图标均为原创内联 SVG。</p>' +
      '</section>' +
      '<div class="ca-toolbar">' +
        '<div class="ca-filters" data-ca-filters>' + GROUPS.map(function (g) {
          var count = g.key === 'all' ? all.length :
            (g.key === 'windows' ? states.length : g.key === 'macos' ? macStates.length : dynamicStates.length);
          return '<button type="button" class="ca-filter' + (g.key === activeGroup ? ' is-active' : '') +
            '" data-group="' + g.key + '">' + esc(g.label) + '<span class="ca-fn">' + count + '</span></button>';
        }).join('') + '</div>' +
        '<div class="ca-search">' +
          '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true">' +
            '<circle cx="10.5" cy="10.5" r="6.5"/><line x1="15.5" y1="15.5" x2="21" y2="21"/></svg>' +
          '<input type="search" data-ca-search placeholder="搜索名称、系统文件、场景或动画键…" aria-label="搜索指针状态">' +
          '<button type="button" class="ca-clear" data-ca-clear hidden aria-label="清空搜索">×</button>' +
        '</div>' +
      '</div>' +
      '<div class="ca-body">' +
        '<div class="ca-main">' +
          '<div class="ca-grid" data-ca-grid></div>' +
          '<div class="ca-empty" data-ca-empty hidden>没有匹配的指针状态，试试其他关键词或切换分类。</div>' +
          renderMapping() +
        '</div>' +
        '<aside class="ca-detail" data-ca-detail aria-live="polite"></aside>' +
      '</div>';

    var grid = root.querySelector('[data-ca-grid]');
    var empty = root.querySelector('[data-ca-empty]');
    var detail = root.querySelector('[data-ca-detail]');
    var stats = root.querySelector('[data-ca-stats]');
    var search = root.querySelector('[data-ca-search]');
    var clearBtn = root.querySelector('[data-ca-clear]');
    var filterBtns = Array.prototype.slice.call(root.querySelectorAll('[data-ca-filters] .ca-filter'));

    function visibleItems() {
      var kw = query.trim().toLowerCase();
      return all.filter(function (it) {
        if (activeGroup !== 'all' && it.os !== activeGroup) return false;
        if (!kw) return true;
        var hay = [it.no, it.zh, it.en, it.category, it.systemFile, it.trigger,
          it.macEquivalent, it.skinMapping, it.skinType, it.animKey || ''].join(' ').toLowerCase();
        return hay.indexOf(kw) !== -1;
      });
    }

    function paint() {
      var items = visibleItems();
      var visibleIds = {};
      items.forEach(function (it) { visibleIds[it.id] = 1; });
      if (items.length && !visibleIds[selectedId]) selectedId = items[0].id;

      grid.innerHTML = items.map(function (it) {
        var kind = it.os === 'windows' ? '' : (it.os === 'macos' ? ' k-mac' : ' k-dyn');
        var kindText = it.os === 'windows' ? '' : (it.os === 'macos' ? 'macOS' : '动态');
        return '<button type="button" class="ca-card' + (it.id === selectedId ? ' is-selected' : '') +
          '" data-id="' + esc(it.id) + '" title="' + esc(it.zh + ' · ' + it.en) + '">' +
          '<span class="ca-card-no">' + esc(it.no) + '</span>' +
          (kindText ? '<span class="ca-card-kind' + kind + '">' + kindText + '</span>' : '') +
          '<span class="ca-pedestal"><span class="ca-disc"></span>' +
            '<i class="ca-dot d1"></i><i class="ca-dot d2"></i><i class="ca-dot d3"></i><i class="ca-dot d4"></i>' +
            '<span class="ca-icon-wrap">' + it.icon + '</span></span>' +
          '<span class="ca-dash"></span>' +
          '<span class="ca-card-zh">' + esc(it.zh) + '</span>' +
          '<span class="ca-card-en">' + esc(it.en) + '</span>' +
          '<span class="ca-card-cat">' + esc(it.category) + '</span>' +
        '</button>';
      }).join('');
      empty.hidden = items.length > 0;
      stats.innerHTML = '共 <b>' + all.length + '</b> 种状态' +
        ((activeGroup !== 'all' || query.trim()) ? ' · 当前显示 <b>' + items.length + '</b> 种' : '');
      detail.innerHTML = renderDetail(byId[selectedId] || states[0], packs);
    }

    filterBtns.forEach(function (btn) {
      btn.addEventListener('click', function () {
        activeGroup = btn.getAttribute('data-group');
        filterBtns.forEach(function (b) { b.classList.toggle('is-active', b === btn); });
        paint();
      });
    });

    search.addEventListener('input', function () {
      query = search.value;
      clearBtn.hidden = !query;
      paint();
    });

    clearBtn.addEventListener('click', function () {
      search.value = '';
      query = '';
      clearBtn.hidden = true;
      paint();
      search.focus();
    });

    grid.addEventListener('click', function (e) {
      var card = e.target.closest ? e.target.closest('.ca-card') : null;
      if (!card || !grid.contains(card)) return;
      selectedId = card.getAttribute('data-id');
      var cards = grid.querySelectorAll('.ca-card');
      for (var i = 0; i < cards.length; i++) {
        cards[i].classList.toggle('is-selected', cards[i] === card);
      }
      detail.innerHTML = renderDetail(byId[selectedId] || states[0], packs);
    });

    paint();

    if (typeof mountEl.replaceChildren === 'function') mountEl.replaceChildren(root);
    else { mountEl.innerHTML = ''; mountEl.appendChild(root); }
    return root;
  }

  /* ---------- 嵌入静态/动态 Tab 的「按状态上传图片」选择器 ---------- */
  function renderPicker(mountEl, opts) {
    if (!mountEl) return;
    opts = opts || {};
    var entries = opts.entries || {};
    var selectedId = opts.selectedId || states[0].id;
    var activeGroup = opts.group || 'all';
    var root = document.createElement('div');
    root.className = 'ca-pick';
    root.innerHTML =
      '<div class="ca-pick-bar">' +
        '<div class="ca-pick-filters">' + GROUPS.map(function (g) {
          return '<button type="button" class="ca-pick-filter' + (g.key === activeGroup ? ' is-active' : '') +
            '" data-group="' + g.key + '">' + esc(g.label) + '</button>';
        }).join('') + '</div>' +
        '<span class="ca-pick-count" data-pick-count></span>' +
      '</div>' +
      '<div class="ca-pick-grid" data-pick-grid></div>';

    var grid = root.querySelector('[data-pick-grid]');
    var countEl = root.querySelector('[data-pick-count]');
    function paint() {
      var items = ALL_STATES.filter(function (it) {
        return activeGroup === 'all' || it.os === activeGroup;
      });
      var configured = ALL_STATES.filter(function (it) { return entries[it.id] && entries[it.id].count > 0; }).length;
      countEl.textContent = '已配置 ' + configured + ' / ' + ALL_STATES.length + ' 个状态';
      grid.innerHTML = items.map(function (it) {
        var en = entries[it.id];
        var has = !!(en && en.count > 0);
        var badge = has ? '<span class="ca-pick-badge' + (en.count > 1 ? ' is-multi' : '') + '">' +
          (en.count > 1 ? en.count + ' 帧' : '已上传') + '</span>' : '';
        return '<button type="button" class="ca-pick-card' + (it.id === selectedId ? ' is-selected' : '') +
          (has ? ' has-image' : '') + '" data-id="' + esc(it.id) + '" title="' + esc(it.zh + ' · ' + it.en + ' → ' + it.animKey) + '">' +
          '<span class="ca-pick-no">' + esc(it.no) + '</span>' + badge +
          '<span class="ca-pick-icon">' + it.icon + '</span>' +
          '<span class="ca-pick-zh">' + esc(it.zh) + '</span>' +
          '<span class="ca-pick-key">' + esc(it.animKey) + '</span>' +
        '</button>';
      }).join('');
    }
    root.querySelector('.ca-pick-filters').addEventListener('click', function (e) {
      var btn = e.target.closest ? e.target.closest('.ca-pick-filter') : null;
      if (!btn) return;
      activeGroup = btn.getAttribute('data-group');
      root.querySelectorAll('.ca-pick-filter').forEach(function (b) { b.classList.toggle('is-active', b === btn); });
      paint();
    });
    grid.addEventListener('click', function (e) {
      var card = e.target.closest ? e.target.closest('.ca-pick-card') : null;
      if (!card) return;
      selectedId = card.getAttribute('data-id');
      grid.querySelectorAll('.ca-pick-card').forEach(function (c) { c.classList.toggle('is-selected', c === card); });
      if (typeof opts.onSelect === 'function') {
        var item = ALL_STATES.filter(function (x) { return x.id === selectedId; })[0];
        if (item) opts.onSelect(item);
      }
    });
    paint();
    if (typeof mountEl.replaceChildren === 'function') mountEl.replaceChildren(root);
    else { mountEl.innerHTML = ''; mountEl.appendChild(root); }
    return root;
  }

  global.CURSOR_ATLAS = {
    states: states,
    macStates: macStates,
    dynamicStates: dynamicStates,
    allStates: ALL_STATES,
    animKeys: ANIM_KEYS,
    render: render,
    renderPicker: renderPicker
  };
})(typeof window !== 'undefined' ? window : globalThis);
