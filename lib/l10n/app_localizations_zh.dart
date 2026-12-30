// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get aiLocalPrivacyPolicy =>
      '本地 AI 模型：您可以主动从 Hugging Face 下载 Qwen3.5 0.8B/2B 或 Gemma 4 E2B（4bit），也可以在确认警告后从 Hugging Face 仓库选择一个 GGUF 模型。列出仓库、读取文件开头和下载时，Hugging Face 会获知您的 IP 地址，但不会收到应用记录。文件按固定到仓库提交的 SHA-256 校验，仅保留在本设备，不进入同步、备份或 ZIP 导出。推理在本设备的处理器上运行，只有您开启时才使用 GPU，不会把提示发送到服务器。删除文件不影响已生成的内容。模型从不自动下载。';

  @override
  String get aiOnlineSources => '在线 AI 来源';

  @override
  String get aiOnlineEmpty => '尚未配置在线来源';

  @override
  String get aiOnlineAdd => '添加来源';

  @override
  String get aiOnlineRemoveBody => '移除此来源及本设备保存的 API 密钥？';

  @override
  String get aiOnlineName => '名称';

  @override
  String get aiOnlineModel => '模型 ID';

  @override
  String get aiOnlineSave => '保存';

  @override
  String get aiOnlineInvalidEndpoint => '请输入完整的 HTTP 或 HTTPS 地址';

  @override
  String get aiOnlineTestSuccess => '连接成功';

  @override
  String get aiOnlineTestFailed => '连接失败';

  @override
  String get aiOnlinePrivacyTitle => '在线 AI 隐私提醒';

  @override
  String get aiOnlineRecipient => '接收服务器';

  @override
  String get aiOnlineSentData =>
      '分类提示词可能包含动漫标题、标签、描述与您的分类名称。推荐可能包含已看或喜欢的动漫标题及候选标题。仅在选择该来源后向提供方发送这些提示词。';

  @override
  String get aiOnlineKeyLocal => 'API 密钥仅以明文保存在本设备，不进入 WebDAV 同步、备份或 ZIP 导出。';

  @override
  String get aiOnlineSelectedOnly => '仅在您明确选择此来源时使用在线 AI，绝不作为自动回退。HTTP 连接不加密。';

  @override
  String get aiOnlineEndpoint => 'API 地址';

  @override
  String get aiOnlineShowKey => '显示密钥';

  @override
  String get aiOnlineHideKey => '隐藏密钥';

  @override
  String get aiOnlineSavedKey => '密钥已保存在本设备';

  @override
  String get aiOnlineTest => '测试连接';

  @override
  String get webdavPrivacyTitle => 'WebDAV 隐私提醒';

  @override
  String get webdavPrivacyIntro => '启用同步前，请了解将发送的数据。';

  @override
  String get webdavPrivacyData => '同步的数据';

  @override
  String get webdavPrivacyOptional => '引用的图片';

  @override
  String get webdavPrivacyDestination => '您配置的服务器';

  @override
  String get webdavPrivacyEncryption => '服务器上的存储';

  @override
  String get webdavPrivacyTransport => '连接安全';

  @override
  String get webdavPrivacyHttps => 'HTTPS 加密传输中的数据，但服务器管理员仍可读取存储的数据。';

  @override
  String get webdavPrivacyHttp => 'HTTP 不加密连接，数据和凭据可能泄露；仅使用私有网络不代表已加密。';

  @override
  String get webdavPrivacyNoThirdParties => '同步仅向您配置的 WebDAV 服务器发送数据。';

  @override
  String get webdavPrivacyConfirm => '我已了解，继续';

  @override
  String get webdavPrivacyInventory => '动漫库、分类、历史和个人资料';

  @override
  String get webdavPrivacyImages => '引用的照片与个人头像';

  @override
  String get webdavPrivacyPlaintext => 'JSON 记录和图片没有应用层加密。服务器访问权限决定谁能读取它们。';

  @override
  String get webdavPrivacyPaused => '同步已暂停，请在本设备上查看并确认隐私提醒。';

  @override
  String get webdavPrivacyReview => '查看提醒';

  @override
  String get aiSourceTitle => 'AI 来源与模型';

  @override
  String get aiSourceAuto => '自动（系统 AI）';

  @override
  String get aiSourceSystem => '系统 AI';

  @override
  String get aiSourceNeedsPreparation => '使用前请准备模型';

  @override
  String get aiLocalModels => '本地模型';

  @override
  String get aiModelInstalled => '已安装';

  @override
  String get aiModelDownloading => '正在下载';

  @override
  String get aiModelVerifying => '正在校验';

  @override
  String get aiModelFailed => '模型操作失败。请检查存储空间和连接后重试。';

  @override
  String get aiModelNotInstalled => '未安装';

  @override
  String get aiModelVerify => '校验';

  @override
  String get aiModelRemove => '移除模型文件';

  @override
  String get aiModelRemoveBody => '仅移除已下载的模型文件，模型记录和生成历史会保留。';

  @override
  String get aiSourceClearBody => 'AI 来源已更改。是否清除之前来源生成的内容？选择保留会保留现有内容。';

  @override
  String get aiSourceKeep => '保留现有内容';

  @override
  String get aiActionCancel => '取消';

  @override
  String get appTitle => 'MyAnime!!!!!';

  @override
  String get navHome => '首页';

  @override
  String get navManage => '管理';

  @override
  String get navStats => '统计';

  @override
  String get navKana => '五十音';

  @override
  String get navSettings => '设置';

  @override
  String homeAiringOn(String date) {
    return '$date 播出';
  }

  @override
  String homeUnwatched(int animeCount, int episodeCount) {
    return '未看番剧 $animeCount 部，$episodeCount 话';
  }

  @override
  String get homeEmpty => '还没有番剧，添加一部开始追番吧！';

  @override
  String get homeCalendarTimeNoteJst => '日历日期使用日本时间（UTC+9）';

  @override
  String get homeCalendarTimeNoteLocal => '日历日期使用设备本地时间；番剧播出时间仍按日本时间计算';

  @override
  String get calendarFormatMonth => '月视图';

  @override
  String get calendarFormatTwoWeeks => '两周';

  @override
  String get calendarFormatWeek => '周';

  @override
  String get animeTitle => '标题';

  @override
  String get animeTitleJa => '日文标题';

  @override
  String get animeSeason => '季度';

  @override
  String get animeStartEp => '起始集';

  @override
  String get animeEndEp => '结束集';

  @override
  String get animeType => '类型';

  @override
  String get animeTypeAuto => '自动';

  @override
  String get animeTypeSingleCour => '单季';

  @override
  String get animeTypeHalfYear => '半年番';

  @override
  String get animeTypeFullYear => '年番';

  @override
  String get animeTypeLongRunning => '长期连载';

  @override
  String get animeTypeAllAtOnce => '一次放出';

  @override
  String get animeAirDay => '播出日';

  @override
  String get animeAirTime => '播出时间';

  @override
  String get animeAirTimeHelper => '日本时间，支持25:00格式';

  @override
  String get animeFirstAirDate => '首播日期';

  @override
  String get animeNotes => '备注';

  @override
  String get animeWatchUrl => '观看链接';

  @override
  String get animeInfoUrl => '信息链接';

  @override
  String get animeOpenUrl => '观看';

  @override
  String get animeOpenInfoUrl => '信息';

  @override
  String get animeRating => '评分';

  @override
  String get animeRatingOverall => '综合';

  @override
  String get animeRatingVisual => '画面/演出';

  @override
  String get animeRatingStory => '剧情';

  @override
  String get animeRatingCharacter => '角色';

  @override
  String get animeRatingMusic => '音乐/音效';

  @override
  String get animeRatingEnjoyment => '观感/推荐度';

  @override
  String get animeRatingAutoHint => '可选，0-10分；综合评分可由子项自动平均。';

  @override
  String get animeRatingOverallHelper => '留空时按子项平均计算';

  @override
  String get animeRatingInvalid => '请输入0到10之间的评分';

  @override
  String get animeRatingManualOverall => '手动综合评分';

  @override
  String get animeRatingAutoOverall => '综合评分由子项平均计算';

  @override
  String get animeLocalArchive => '本地存档';

  @override
  String get animeLocalArchiveHint => '选填。是否保留了本地下载资源。';

  @override
  String get animeLocalArchiveArchived => '已下载到本地';

  @override
  String get animeLocalArchiveNone => '未下载';

  @override
  String get animeArchiveSource => '片源';

  @override
  String get animeArchiveResolution => '分辨率';

  @override
  String get animeArchiveOther => '其他';

  @override
  String get animeArchiveCopies => '存档份数';

  @override
  String get animeArchiveCopiesInvalid => '请输入正整数';

  @override
  String animeArchiveCopiesValue(int count) {
    return '×$count';
  }

  @override
  String get animeArchiveLocation => '资料仓库代码或位置';

  @override
  String get animeArchiveLocationHint => '例如 NAS-01、HDD-C3';

  @override
  String get searchAnimeInfo => '搜索番剧信息';

  @override
  String get searchHint => '输入标题搜索…';

  @override
  String get searchButton => '搜索';

  @override
  String get searchNoResults => '未找到结果';

  @override
  String searchCoverFetchFailed(String error) {
    return '封面获取失败: $error';
  }

  @override
  String get searchCoverImage => '封面图';

  @override
  String get searchFetchCover => '获取';

  @override
  String get searchCurrent => '当前';

  @override
  String get searchFetched => '获取到';

  @override
  String get searchApply => '应用';

  @override
  String get searchSort => '排序';

  @override
  String get searchSortRelevance => '相关度';

  @override
  String get searchSortAirDate => '首播日期';

  @override
  String get searchSortEpisodes => '集数';

  @override
  String get searchSortSource => '来源';

  @override
  String get searchFilter => '过滤';

  @override
  String get searchFilterSources => '来源';

  @override
  String get searchFilterWithCover => '仅显示有封面的结果';

  @override
  String get searchFilterWithAirDate => '仅显示有播出日期的结果';

  @override
  String get searchFilterReset => '重置过滤条件';

  @override
  String get searchGroupBySource => '按来源分组';

  @override
  String searchResultCount(int shown, int total) {
    return '共 $total 条，显示 $shown 条';
  }

  @override
  String get searchNoMatchingResults => '没有符合当前过滤条件的结果';

  @override
  String get searchDetailsTitle => '结果详情';

  @override
  String get searchAllTitles => '全部名称';

  @override
  String get searchDetailsHint => '长按结果可查看完整名称与详细信息';

  @override
  String get searchExternalMeta => '资料库信息';

  @override
  String searchExternalMetaValue(int count, String source) {
    return '来自 $source 的 $count 项信息';
  }

  @override
  String searchProgressRound1(int done, int total) {
    return '正在搜索来源 $done / $total…';
  }

  @override
  String searchProgressRound2(int done, int total) {
    return '跨语言补搜 $done / $total…';
  }

  @override
  String get searchSourceFailed => '失败';

  @override
  String searchSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条',
      zero: '无结果',
    );
    return '$_temp0';
  }

  @override
  String get animeStudios => '制作公司';

  @override
  String get animeGenres => '类型标签';

  @override
  String get animeFormat => '作品形式';

  @override
  String get animeStatus => '播出状态';

  @override
  String get animeDuration => '单集时长';

  @override
  String animeDurationValue(int minutes) {
    return '$minutes 分钟/集';
  }

  @override
  String get animeEndDate => '完结日期';

  @override
  String get animeAlternateTitles => '别名';

  @override
  String get animeExternalMeta => '资料库信息';

  @override
  String get animeExternalRatings => '外部评分';

  @override
  String animeExternalVotes(int votes) {
    return '$votes 人评分';
  }

  @override
  String animeExternalRank(int rank) {
    return '排名 #$rank';
  }

  @override
  String get animeRefreshMeta => '刷新资料库信息';

  @override
  String get animeRefreshMetaDone => '资料库信息已更新';

  @override
  String animeRefreshMetaFailed(String error) {
    return '刷新失败：$error';
  }

  @override
  String get animeRefreshMetaNone => '没有可用于刷新的来源页面';

  @override
  String animeRefreshedAt(String date) {
    return '更新于 $date';
  }

  @override
  String get metaUpdatesTitle => '可用更新';

  @override
  String get metaUpdatesTooltip => '可用更新';

  @override
  String get metaUpdatesEmpty => '暂无可用更新';

  @override
  String get metaUpdatesEmptyHint => '资料不全的记录会在后台自动查找。';

  @override
  String metaUpdatesCount(int count) {
    return '$count 条可用';
  }

  @override
  String get metaUpdatesApply => '应用';

  @override
  String get metaUpdatesDismiss => '忽略';

  @override
  String get metaUpdatesApplyPage => '更新本页';

  @override
  String get metaUpdatesApplyAll => '全部更新';

  @override
  String get metaUpdatesConfirmTitle => '确认更新';

  @override
  String metaUpdatesConfirmPage(int count) {
    return '应用本页的 $count 条更新？';
  }

  @override
  String metaUpdatesConfirmAll(int count) {
    return '应用全部 $count 条更新？';
  }

  @override
  String metaUpdatesConfirmAgain(int count) {
    return '这会一次修改 $count 条记录，确定应用？';
  }

  @override
  String metaUpdatesApplied(int count) {
    return '已更新 $count 条记录';
  }

  @override
  String get metaUpdatesManualPick => '需要手动选择';

  @override
  String get metaUpdatesManualPickHint => '没有足够可靠的匹配，请打开该记录手动搜索。';

  @override
  String metaUpdatesExcludedManual(int count) {
    return '已排除 $count 条需要手动选择的记录';
  }

  @override
  String get metaUpdatesCurrent => '当前';

  @override
  String get metaUpdatesProposed => '更新为';

  @override
  String get metaUpdatesEmptyValue => '（空）';

  @override
  String metaUpdatesFrom(String source) {
    return '来自 $source';
  }

  @override
  String metaUpdatesMatch(int percent) {
    return '匹配度 $percent%';
  }

  @override
  String get metaUpdatesNothingSelected => '请至少选择一个字段';

  @override
  String get metaUpdatesScan => '检查更新';

  @override
  String get metaUpdatesScanStop => '停止检查';

  @override
  String metaUpdatesScanProgress(int done, int total) {
    return '已检查 $done / $total';
  }

  @override
  String metaUpdatesScanFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已找到 $count 项',
      zero: '暂未发现',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '检查完成，找到 $count 项可用更新',
      zero: '检查完成，未发现可用更新',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanCancelled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已停止检查，找到 $count 项可用更新',
      zero: '已停止检查，未发现可用更新',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesScanUpToDate => '所有资料都已是最新';

  @override
  String get metaUpdatesScanOffline => '当前没有网络连接';

  @override
  String get metaUpdatesManualSearch => '手动搜索';

  @override
  String get settingsMetaAutoUpdate => '后台更新资料库信息';

  @override
  String get settingsMetaAutoUpdateDesc =>
      '应用打开时，自动刷新已保存的资料库信息，并为资料不全的记录查找在线资料。';

  @override
  String get settingsMetaPolicyOff => '关闭';

  @override
  String get settingsMetaPolicyNoCellular => '不使用蜂窝数据';

  @override
  String get settingsMetaPolicyAlways => '任何网络';

  @override
  String get settingsMetaPolicyHint => '只能识别链路类型，无法判断是否计费——手机热点同样会被识别为 Wi-Fi。';

  @override
  String get settingsMetaPrefetchCovers => '预下载封面图';

  @override
  String get settingsMetaPrefetchCoversDesc => '默认关闭。封面是这份缓存里唯一的大体积数据，其余均为纯文字。';

  @override
  String get copyAction => '复制';

  @override
  String get copiedToClipboard => '已复制到剪贴板';

  @override
  String get animeEpisodes => '集';

  @override
  String get animeEpisodeList => '剧集列表';

  @override
  String animeEpisodeShort(int ep) {
    return '第$ep集';
  }

  @override
  String get animeAdd => '添加番剧';

  @override
  String get animeEdit => '编辑番剧';

  @override
  String get animeSearchHint => '搜索番剧…';

  @override
  String get animeNoResults => '本季暂无番剧';

  @override
  String get animeFieldRequired => '必填';

  @override
  String animeMissingFields(String fields) {
    return '请填写以下字段：$fields';
  }

  @override
  String get animeWatched => '已看';

  @override
  String get animeUnwatched => '未看';

  @override
  String get animeSkipped => '跳过';

  @override
  String get animeShiftForward => '向前移动一周（本集及之后）';

  @override
  String get animeShiftBackward => '向后移动一周（本集及之后）';

  @override
  String get animeMarkAllWatched => '全部已看';

  @override
  String get animeMarkAllUnwatched => '全部取消';

  @override
  String get animeResetSchedule => '重置日程';

  @override
  String get animeResetScheduleConfirm => '将所有集数的日期调整重置为按首播日期计算的原始日程？';

  @override
  String get animeAbandon => '放弃番剧';

  @override
  String get animeResume => '继续追番';

  @override
  String get animePrevSeason => '上一季';

  @override
  String get animeNextSeason => '下一季';

  @override
  String get seriesTitle => '系列';

  @override
  String get seriesAuto => '自动归入';

  @override
  String get seriesCurated => '手动关联的系列';

  @override
  String get seriesManage => '管理系列…';

  @override
  String get seriesLinkTo => '关联到系列…';

  @override
  String get seriesAddNext => '添加下一季';

  @override
  String get seriesRemove => '移出系列';

  @override
  String get seriesLetAppDecide => '交给应用自动判断';

  @override
  String get seriesSearchHint => '在番剧库中搜索';

  @override
  String get seriesSuggestions => '建议';

  @override
  String get seriesMembers => '本系列';

  @override
  String get seriesNoMatches => '没有匹配的番剧';

  @override
  String get seriesSaveOrder => '保存顺序';

  @override
  String get syncSeriesLinked => '系列：手动关联';

  @override
  String get syncSeriesStandalone => '系列：独立（不归入系列）';

  @override
  String get syncSeriesAuto => '系列：自动';

  @override
  String get recommendationsTitle => '接下来看什么';

  @override
  String get recommendationsEmpty => '暂时没有可推荐的番剧。添加还没开始看的番剧，或看完一季后会推荐下一季。';

  @override
  String get recommendationsNotInterested => '不感兴趣';

  @override
  String get recommendationsNotInLibrary => '番剧库里还没有';

  @override
  String reasonNextAfter(String title) {
    return '《$title》的下一部';
  }

  @override
  String reasonLikeCategories(String categories) {
    return '与你评分高的作品相似：$categories';
  }

  @override
  String reasonSameStudio(String title) {
    return '与《$title》同一制作公司';
  }

  @override
  String get reasonCatchUp => '有新的集数待补';

  @override
  String get settingsRecommendations => '推荐';

  @override
  String get settingsRecommendationsDesc =>
      '从你自己的番剧库中推荐接下来看什么。「不感兴趣」只在本设备上隐藏该推荐。';

  @override
  String syncCategories(String list) {
    return '分类：$list';
  }

  @override
  String get syncCategoriesAuto => '分类：自动';

  @override
  String get categoryAction => '动作';

  @override
  String get categoryAdventure => '冒险';

  @override
  String get categoryComedy => '喜剧';

  @override
  String get categoryDrama => '剧情';

  @override
  String get categoryRomance => '恋爱';

  @override
  String get categorySliceOfLife => '日常';

  @override
  String get categoryFantasy => '奇幻';

  @override
  String get categoryIsekai => '异世界';

  @override
  String get categorySciFi => '科幻';

  @override
  String get categoryMecha => '机战';

  @override
  String get categoryMystery => '悬疑';

  @override
  String get categorySuspense => '惊悚';

  @override
  String get categoryHorror => '恐怖';

  @override
  String get categoryPsychological => '心理';

  @override
  String get categorySupernatural => '超自然';

  @override
  String get categorySports => '运动';

  @override
  String get categoryMusic => '音乐';

  @override
  String get categorySchool => '校园';

  @override
  String get categoryHistorical => '历史';

  @override
  String get categoryMilitary => '军事';

  @override
  String get categoryGourmet => '美食';

  @override
  String get categoryHealing => '治愈';

  @override
  String get categoryMagicalGirl => '魔法少女';

  @override
  String get categoriesTitle => '分类';

  @override
  String get categoriesEdit => '编辑分类';

  @override
  String get categoriesReset => '恢复自动';

  @override
  String get categoriesNone => '无分类';

  @override
  String get categoriesYours => '由你选择';

  @override
  String get settingsAutoCategories => '自动分类';

  @override
  String get settingsAutoCategoriesDesc => '根据资料库给出的类型标签为每部番剧分类。你自己选的分类始终优先。';

  @override
  String get aiCategorizeNow => '立即分类';

  @override
  String aiCategorizeProgress(int pending, int total) {
    return '还有 $pending / $total 部待分类';
  }

  @override
  String get manageFilterCategory => '分类';

  @override
  String get manageFilterAllCategories => '全部分类';

  @override
  String seriesMissingSequel(String title, String source) {
    return '下一部：$title（$source）';
  }

  @override
  String get seriesMissingSequelHint => '资料库中列出、但番剧库里还没有。点按即可添加。';

  @override
  String get seriesSuggestionSpinOff => '衍生作品';

  @override
  String get seriesSuggestionAlternative => '不同版本';

  @override
  String get aiSectionTitle => '分类与推荐';

  @override
  String get aiUseOnDevice => '使用 AI 功能';

  @override
  String get aiUseOnDeviceDesc =>
      '默认关闭。使用下方选择的 AI 来源，为资料库没有给出分类的番剧补上分类，为推荐写一句简短理由，并在统计页面写出简短摘要。端侧来源的内容不会离开本设备；在线来源会把请求发送给该服务商。';

  @override
  String get aiNeedsFeature => '请先开启自动分类或推荐。';

  @override
  String get aiStatusAvailable => '可以使用';

  @override
  String get aiStatusUnavailable => '本设备不支持';

  @override
  String get aiStatusUnreachable => '无法访问 AI 来源';

  @override
  String get aiStatusUnknown => '设备返回了本版本无法识别的状态';

  @override
  String get aiStatusDownloadable => '需要下载一次';

  @override
  String get aiStatusDownloading => '正在准备模型…';

  @override
  String get aiStatusNotEnabled => 'Apple Intelligence 已关闭';

  @override
  String get aiStatusUnsupportedApple =>
      '需要支持 Apple Intelligence 的 iOS 26 或 macOS 26';

  @override
  String get aiTurnOnAppleIntelligence =>
      '请在系统设置中开启 Apple Intelligence，然后重新检查。';

  @override
  String get aiCheckAgain => '重新检查';

  @override
  String get aiDownload => '下载';

  @override
  String aiDownloadedBytes(String megabytes) {
    return '已下载 $megabytes MB';
  }

  @override
  String get aiDownloadNote => '模型由 Android 下载，不是本应用，并且只在你点「下载」时才开始。';

  @override
  String get aiPreferFast => '使用更快的模型';

  @override
  String get aiPreferFastBody => '回答来得更快，通常也更简短。';

  @override
  String get aiModelStorageNote => '模型属于 Android，与使用它的其他应用共用，因此无法在这里删除。';

  @override
  String get aiModelAppleNote => '模型属于 Apple Intelligence，由系统管理。';

  @override
  String get aiTechnicalDetails => '技术详情';

  @override
  String aiCoreVersion(String version) {
    return 'AICore $version';
  }

  @override
  String get aiCoreMissing => '本设备未安装 AICore。';

  @override
  String get aiGeneratedLabel => '在本设备上生成——可能有误';

  @override
  String get aiInsightTitle => 'AI 洞察';

  @override
  String get aiRegenerate => '重新生成';

  @override
  String get aiInsightSkipped => '模型拒绝对这些数据发表意见。';

  @override
  String get aiGenerating => '正在思考…';

  @override
  String get aiQuotaHint => '本设备今天的模型使用次数已达上限，请明天再试。';

  @override
  String get aiForegroundHint => '模型工作时请保持应用在前台。';

  @override
  String get aiInsightFailed => '模型这次没能给出回答。';

  @override
  String aiGeneratedAt(String time) {
    return '生成于 $time';
  }

  @override
  String get aiOpenSettings => '设置';

  @override
  String get aiLanguageUnsupported => '端侧模型无法使用这种语言写作。';

  @override
  String get aiGeneratedOnlineUnknownLabel => '在线生成——可能有误';

  @override
  String aiGeneratedOnlineLabel(String provider) {
    return '由在线来源 $provider 生成——可能有误';
  }

  @override
  String get save => '保存';

  @override
  String get cancel => '取消';

  @override
  String get delete => '删除';

  @override
  String get commonDelete => '确认删除';

  @override
  String commonDeleteConfirm(String item) {
    return '删除「$item」？';
  }

  @override
  String get commonDontAskMinutes => '5分钟内不再询问';

  @override
  String get commonCancel => '取消';

  @override
  String get listColumns => '列数';

  @override
  String get listColumnsAuto => '自动';

  @override
  String listColumnsCount(int count) {
    return '$count 列';
  }

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageSystem => '跟随系统';

  @override
  String get settingsHomeCalendarLayout => '首页日历样式';

  @override
  String get settingsHomeCalendarLayoutLocal => '本地';

  @override
  String get settingsHomeCalendarLayoutJapanese => '日本（日月火水木金土）';

  @override
  String get settingsWeekStartDay => '每周开始于';

  @override
  String get settingsWeekStartLockedJapanese => '日本日历固定从周日开始';

  @override
  String get settingsHomeCalendarTimeBasis => '首页日历时间';

  @override
  String get settingsHomeCalendarTimeBasisJst => '日本时间';

  @override
  String get settingsHomeCalendarTimeBasisLocal => '本地时间';

  @override
  String get settingsHomeCalendarTimeBasisDesc => '番剧播出时间仍按日本时间计算。';

  @override
  String get settingsReminder => '每日提醒';

  @override
  String get settingsReminderOff => '已关闭';

  @override
  String get settingsReminderTime => '提醒时间';

  @override
  String get settingsKanaTab => '五十音速查';

  @override
  String get settingsKanaTabDesc =>
      '显示五十音标签页。如需练习假名等更多功能，请使用独立应用 MyNihongo!!!!!。';

  @override
  String get settingsUiStyle => '界面风格';

  @override
  String get settingsUiStyleDesc =>
      'Expressive 使用更圆润的形状、更粗的标题和悬浮导航栏。Material 3 为标准外观，使用通栏导航栏。';

  @override
  String get settingsUiStyleMaterial3 => 'Material 3';

  @override
  String get settingsUiStyleExpressive => 'Expressive';

  @override
  String get settingsNavPlacement => '导航栏位置';

  @override
  String get settingsNavPlacementDesc =>
      '全部放在底部；宽屏（折叠屏展开、平板、桌面）时放在侧边；或全部放在侧边（手机上不推荐）。';

  @override
  String get settingsNavPlacementBottom => '全部底部';

  @override
  String get settingsNavPlacementSideOnWide => '宽屏侧边';

  @override
  String get settingsNavPlacementSide => '全部侧边';

  @override
  String get settingsRailSide => '侧边导航栏位置';

  @override
  String get settingsRailSideDesc => '侧边导航栏显示在窗口的哪一侧。';

  @override
  String get settingsRailSideLeft => '左侧';

  @override
  String get settingsRailSideRight => '右侧';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsData => '数据';

  @override
  String get settingsSelectItem => '从左侧列表中选择一项';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsPrivacyPolicy => '隐私政策';

  @override
  String get settingsLicense => '许可证 (GPLv3)';

  @override
  String get settingsLicenses => '开源许可证';

  @override
  String get settingsConfirm => '确认';

  @override
  String get settingsWebDAVSync => 'WebDAV 同步';

  @override
  String get settingsWebDAVServerURL => '服务器地址';

  @override
  String get settingsWebDAVUsername => '用户名';

  @override
  String get settingsWebDAVPassword => '密码';

  @override
  String get settingsWebDAVRemotePath => '远程路径';

  @override
  String get settingsWebDAVNextcloud => 'Nextcloud 预设';

  @override
  String get settingsWebDAVTestConnection => '测试连接';

  @override
  String get settingsWebDAVAutoSync => '自动同步';

  @override
  String get settingsWebDAVAutoSyncDesc => '编辑后和应用恢复时自动同步';

  @override
  String get settingsWebDAVSyncNow => '立即同步';

  @override
  String get settingsWebDAVSyncing => '同步中…';

  @override
  String get settingsWebDAVDisconnect => '断开连接';

  @override
  String get settingsWebDAVConfigSaved => '配置已保存';

  @override
  String get settingsWebDAVConfigRemoved => '配置已移除';

  @override
  String get settingsWebDAVConnectionSuccess => '连接成功';

  @override
  String get settingsWebDAVConnectionFailed => '连接失败';

  @override
  String get settingsWebDAVSyncSuccess => '同步完成';

  @override
  String get settingsWebDAVSyncFailed => '同步失败';

  @override
  String get settingsWebDAVAutoSyncFailed => '自动同步失败';

  @override
  String get settingsWebDAVAutoSyncConflict => '自动同步发现冲突';

  @override
  String get settingsWebDAVLastSuccess => '上次成功同步';

  @override
  String settingsWebDAVSyncImageWarnings(int count) {
    return '同步完成，但$count张封面传输失败';
  }

  @override
  String get settingsWebDAVForceUpload => '强制上传';

  @override
  String get settingsWebDAVForceDownload => '强制下载';

  @override
  String get settingsWebDAVForceUploadConfirmTitle => '确认强制上传？';

  @override
  String get settingsWebDAVForceUploadConfirmBody =>
      '将用本地数据和图片覆盖远程内容。上次同步后远程的更改将丢失。';

  @override
  String get settingsWebDAVForceDownloadConfirmTitle => '确认强制下载？';

  @override
  String get settingsWebDAVForceDownloadConfirmBody =>
      '将用远程数据和图片替换本地内容。上次同步后本地的更改将丢失。';

  @override
  String get syncPhaseConnecting => '正在连接…';

  @override
  String syncPhaseDownloadingData(String file, int current, int total) {
    return '正在下载 $file（$current/$total）';
  }

  @override
  String syncPhaseMerging(String file) {
    return '正在合并 $file…';
  }

  @override
  String syncPhaseUploadingData(String file) {
    return '正在上传 $file…';
  }

  @override
  String syncPhaseUploadingImages(int current, int total) {
    return '正在上传图片（$current/$total）';
  }

  @override
  String syncPhaseDownloadingImages(int current, int total) {
    return '正在下载图片（$current/$total）';
  }

  @override
  String get commonOk => '确定';

  @override
  String get backupTitle => '备份';

  @override
  String get backupSubtitle => '本机备份与恢复点';

  @override
  String get backupIncremental => '增量备份';

  @override
  String get backupIncrementalHelp =>
      '保存变更和引用的图片。请完整保留 timeline-v3 文件夹，旧版应用无法读取这些恢复点。';

  @override
  String get backupCreate => '创建备份';

  @override
  String get backupCreated => '备份已创建';

  @override
  String get backupAutoBackup => '自动备份';

  @override
  String get backupRetention => '保留期限';

  @override
  String get backupKeepForever => '永久保留';

  @override
  String backupKeepDays(int days) {
    return '$days 天';
  }

  @override
  String backupHistory(int count) {
    return '历史记录 ($count)';
  }

  @override
  String get backupNoBackups => '暂无备份';

  @override
  String get backupRestore => '还原';

  @override
  String get backupRestoreConfirm => '这将使用备份覆盖所选数据，是否继续？';

  @override
  String get backupRestored => '备份已还原';

  @override
  String get backupRestoreFailed => '还原失败';

  @override
  String backupRestoreMissingImages(int count) {
    return '已还原，但备份图片存储中缺少 $count 张图片';
  }

  @override
  String get backupDeleteConfirm => '删除此备份？此操作无法撤销。';

  @override
  String get backupRestoreModules => '选择要还原的模块';

  @override
  String get backupSelectAll => '全选';

  @override
  String get backupFailed => '备份失败';

  @override
  String get backupAutoBackupDesc => '每天自动创建一次备份';

  @override
  String get backupLocalOnlyNote => '恢复点仅保存在本机。WebDAV 只同步当前数据。';

  @override
  String get backupLatest => '最近备份';

  @override
  String get backupFull => '全量备份';

  @override
  String get backupProtection => '恢复前保护点';

  @override
  String backupChangeCount(int count) {
    return '$count 项变更';
  }

  @override
  String get backupUnchanged => '与上次备份相比没有变化';

  @override
  String get backupRestoreWarning => '恢复会暂停自动同步，请核对数据后再开启。';

  @override
  String get replicaTitle => 'WebDAV v2 · 增量同步';

  @override
  String get replicaIntro => '仅同步变更的记录和图片。切换前先检查服务器。';

  @override
  String get replicaConfigure => '请先保存 WebDAV 连接，保留原来的目录路径。';

  @override
  String get replicaStart => '设置新版同步';

  @override
  String get replicaCheck => '检查服务器';

  @override
  String get replicaDisclosure =>
      '将用临时测试文件检查下方目录。确认切换后，本机使用 SQLite，原文件保留。旧版应用看不到新版的修改。服务器能读取同步内容，请使用 HTTPS。';

  @override
  String get replicaLocalSource => '使用本机数据，跳过旧版云端';

  @override
  String get replicaLegacySource => '预览旧版云端数据';

  @override
  String get replicaChoose => '此目录还没有新版资料库。请选择初始数据。若导入旧版云端数据，请先暂停其他旧设备上的编辑。';

  @override
  String get replicaJoin => '加入已有的新版资料库';

  @override
  String get replicaInitialize => '在此创建新版资料库';

  @override
  String get replicaReview => '审阅差异';

  @override
  String get replicaReviewHint =>
      '展开条目可比较内容。加入或导入时默认使用云端版本，请勾选要保留的本机修改。原始文件仍在本机。切换后自动同步默认关闭。';

  @override
  String get replicaActivate => '确认切换至新版同步';

  @override
  String get replicaReady => '本机已使用新版同步。请保持当前服务器、账号和目录。';

  @override
  String get replicaPending => '待同步变更';

  @override
  String get replicaRevision => '云端版本';

  @override
  String get replicaConflicts => '待处理冲突';

  @override
  String get replicaLocal => '本机';

  @override
  String get replicaCloud => '云端';

  @override
  String get replicaAbsent => '无此条目';

  @override
  String get replicaApply => '应用选择';

  @override
  String get replicaPaused =>
      '恢复后已暂停发布。请检查恢复的数据。确认后，下次同步可将修改和删除上传至云端。自动同步将保持关闭。';

  @override
  String get replicaApprove => '允许恢复后同步';

  @override
  String get replicaFailure => '操作未完成。请检查网络和可用空间后重试。';

  @override
  String get replicaAddress =>
      '请检查 WebDAV 地址和目录。使用 Nextcloud 时，请从“文件”设置复制 WebDAV 地址。';

  @override
  String get replicaLocked => '服务器暂时锁定了文件。请等其他上传结束后，在原目录重试。';

  @override
  String get replicaLimited => '服务器正在限制请求频率，请稍等几分钟再试。';

  @override
  String get replicaQuota => '云端空间不足，请检查账号的存储配额后重试。';

  @override
  String get replicaServer => 'WebDAV 请求失败，请检查服务器和代理设置后重试。';

  @override
  String get replicaNetwork => '无法连接服务器，请检查网络、WebDAV 地址和 HTTPS 证书。';

  @override
  String get replicaUnsupported =>
      '服务器未通过并发写入测试。请使用支持排他创建和强 ETag 的 WebDAV 服务器。';

  @override
  String get replicaChanged => '数据已变化或有操作尚未完成。请先完成原有同步或处理冲突，再重新打开设置。';

  @override
  String get replicaDenied => '请检查账号、密码和目录权限。';

  @override
  String get replicaInvalid => '请核对应用目录、数据格式及引用图片。数据校验失败，无法启用。';

  @override
  String get replicaReconnect => '请重新连接原服务器、账号和目录。本机新版数据仍保留。';

  @override
  String get replicaWorking => '正在处理数据…';

  @override
  String get replicaVerify => '正在核对本机数据';

  @override
  String get replicaPublish => '正在上传并核验资料库';

  @override
  String get replicaInstall => '正在切换本机存储';

  @override
  String get replicaRefresh => '刷新预览';

  @override
  String get replicaRecheck => '查看已登记的资料库';

  @override
  String get replicaBusy => '有其他操作正在进行。此页已保留预览和选择，等操作完成后再确认。';

  @override
  String get replicaLegacyConflict => '旧版同步还有未处理的冲突。请关闭向导，点「立即同步」，逐项检查冲突。';

  @override
  String get replicaLegacyUncertain =>
      '旧版有一次上传结果尚未确认。请关闭向导，用原账号和目录执行「立即同步」来核对。';

  @override
  String get replicaLocalChanged => '预览后本机数据有变化。请刷新预览，重新核对后再确认。';

  @override
  String get replicaRemoteChanged => '云端资料库已变化。请重新检查原目录，核对最新版本。';

  @override
  String get replicaLegacyBusy => '旧版云端目录仍有同步锁。请等旧设备同步完成后重新预览。';

  @override
  String get replicaLegacyEmpty => '这里没有旧版云端数据。请核对目录，或在确认本机数据完整后选择使用本机数据。';

  @override
  String get replicaReconcile => '服务器可能已登记资料库。请保留原目录，重新检查后加入已有资料库。';

  @override
  String get replicaLocalReview =>
      '确认后会将这些记录和图片上传到上方目录，本机切换到 SQLite。原文件会保留，自动同步默认关闭。';

  @override
  String get replicaSource => '选择初始数据';

  @override
  String get backupIncrementalFailed => '增量备份失败。可先关闭「增量备份」并创建全量备份，再核对记录和引用图片。';

  @override
  String get replicaImages => '图片';

  @override
  String get syncPending => '本机修改待同步';

  @override
  String get syncUncertain => '上传结果尚未确认，下次同步会先核对云端。';

  @override
  String get syncRetry => '下次重试';

  @override
  String get backupActionFailed => '操作未完成，请检查存储空间后重试。';

  @override
  String get backupModuleAnime => '动画数据';

  @override
  String get backupCorrupt => '已损坏';

  @override
  String get backupRestoredSyncDisabled => '备份已还原。为保护还原的数据，已停用自动同步。';

  @override
  String get backupForceUploadPrompt =>
      '现在将还原的数据上传到 WebDAV 吗？远程数据将被还原后的本地数据覆盖。';

  @override
  String get backupForceUploadSkip => '暂不';

  @override
  String get backupForceUploadDone => '强制上传完成';

  @override
  String get backupForceUploadFailed => '强制上传失败';

  @override
  String get exportData => '导出数据';

  @override
  String get importData => '导入数据';

  @override
  String get exportSuccess => '数据导出成功';

  @override
  String get importSuccess => '数据导入成功';

  @override
  String get importFailed => '导入失败';

  @override
  String get importConfirm => '这将覆盖当前数据，确定继续？';

  @override
  String get settingsStorageLocation => '存储位置';

  @override
  String get settingsStoragePathHint => '输入自定义数据存储目录路径，留空使用默认位置。';

  @override
  String get settingsDirectoryPath => '目录路径';

  @override
  String get settingsResetDefault => '恢复默认';

  @override
  String get settingsResetDefaultLocation => '存储位置已恢复默认';

  @override
  String get settingsStoragePathUpdated => '存储位置已更新';

  @override
  String get dataMigration => '打开数据目录';

  @override
  String get dataMigrationDesc => '打开应用数据文件夹';

  @override
  String get homeCalendarJst => '日历日期为 JST（日本标准时间 UTC+9）';

  @override
  String get animeShare => '分享';

  @override
  String get shareCopied => '图片已复制到剪贴板';

  @override
  String get shareCopy => '复制';

  @override
  String get shareSaveAs => '另存为';

  @override
  String get shareSaveAll => '全部保存';

  @override
  String sharePagesLabel(int count) {
    return '$count 页';
  }

  @override
  String get shareSaved => '图片已保存';

  @override
  String get shareFailed => '分享失败';

  @override
  String get shareUrlOptions => '包含链接';

  @override
  String get statsTitle => '统计';

  @override
  String get statsQuarter => '季度';

  @override
  String get statsYear => '年度';

  @override
  String get statsAll => '全部';

  @override
  String get statsTracked => '追番';

  @override
  String get statsCompleted => '看完';

  @override
  String get statsDropped => '放弃';

  @override
  String get statsWatching => '在追';

  @override
  String get statsNotStarted => '未开始';

  @override
  String get statsTrend => '趋势';

  @override
  String get statsRanking => '排行';

  @override
  String get statsRankingFilters => '筛选';

  @override
  String get statsRankingTimeFilter => '时间';

  @override
  String get statsRankingTypeFilter => '类型';

  @override
  String get statsRankingAllTypes => '全部类型';

  @override
  String get statsRankingSortBy => '排序依据';

  @override
  String get statsRankingScoreSource => '评分来源';

  @override
  String get statsRankingScoreSourcePersonal => '我的评分';

  @override
  String get statsRankingScoreSourceExternal => '资料库';

  @override
  String get statsRankingExternalSource => '资料库来源';

  @override
  String get statsRankingExternalAverage => '所有来源平均';

  @override
  String get statsRankingDescending => '从高到低';

  @override
  String get statsRankingAscending => '从低到高';

  @override
  String get statsRankingDescShort => '降序';

  @override
  String get statsRankingAscShort => '升序';

  @override
  String get statsRankingCustomRange => '自定义范围';

  @override
  String get statsRankingSelectYear => '选择年度';

  @override
  String get statsRankingStartQuarter => '开始季度';

  @override
  String get statsRankingEndQuarter => '结束季度';

  @override
  String get statsRankingEmpty => '没有符合筛选条件的已评分番剧';

  @override
  String statsRankingCount(int count) {
    return '$count 部已评分番剧';
  }

  @override
  String get manageJumpToQuarter => '跳转到季度';

  @override
  String get manageNoSearchResults => '没有匹配的番剧';

  @override
  String get manageFilterArchive => '本地存档';

  @override
  String get manageFilterAll => '全部';

  @override
  String get manageFilterArchived => '已存档';

  @override
  String get manageFilterNotArchived => '未存档';

  @override
  String get manageOther => '其他';

  @override
  String get dayMon => '周一';

  @override
  String get dayTue => '周二';

  @override
  String get dayWed => '周三';

  @override
  String get dayThu => '周四';

  @override
  String get dayFri => '周五';

  @override
  String get daySat => '周六';

  @override
  String get daySun => '周日';

  @override
  String get seasonWinter => '冬';

  @override
  String get seasonSpring => '春';

  @override
  String get seasonSummer => '夏';

  @override
  String get seasonFall => '秋';

  @override
  String reminderAiringToday(int animeCount, int episodeCount) {
    return '今日放送 $animeCount 部番剧，$episodeCount 话';
  }

  @override
  String reminderUnwatched(int animeCount, int episodeCount) {
    return '待看 $animeCount 部番剧，$episodeCount 话';
  }

  @override
  String syncConflictTitle(String name) {
    return '同步冲突: $name';
  }

  @override
  String get syncConflictDesc => '该番剧在上次同步后在两台设备上均被修改。';

  @override
  String get syncLocalVersion => '本地版本:';

  @override
  String get syncRemoteVersion => '远程版本:';

  @override
  String syncModifiedAt(String time) {
    return '修改时间: $time';
  }

  @override
  String syncEpisodeRange(int start, int end) {
    return '集数: $start〜$end';
  }

  @override
  String syncWatched(int count) {
    return '已观看: $count';
  }

  @override
  String get syncKeepLocal => '保留本地';

  @override
  String get syncKeepRemote => '保留远程';

  @override
  String searchEpisodesCount(int count) {
    return '$count话';
  }

  @override
  String get animeSeasonHint => '第1季';

  @override
  String get shareTypeTitle => '分享方式';

  @override
  String get shareAsImage => '分享为图片';

  @override
  String get shareAsData => '分享为数据文件';

  @override
  String get shareAsTxt => '导出为 TXT（仅名称）';

  @override
  String get statsShareTxtEmpty => '没有可导出的番剧';

  @override
  String get importAnimeSuccess => '番剧导入成功';

  @override
  String get importAnimeFailed => '导入失败';

  @override
  String get statsShare => '分享统计';

  @override
  String statsShareSummary(String scope, int count) {
    return '$scope · $count 部番剧';
  }

  @override
  String get importBundleTitle => '导入番剧';

  @override
  String importBundleCount(int count) {
    return '文件中找到 $count 部番剧';
  }

  @override
  String importBundleConflictTitle(String name) {
    return '导入冲突: $name';
  }

  @override
  String get importBundleConflictDesc => '这部番剧已存在于你的资料库中。';

  @override
  String get importBundleLocalVersion => '本地版本:';

  @override
  String get importBundleImportedVersion => '导入版本:';

  @override
  String get importBundleKeepLocal => '保留本地';

  @override
  String get importBundleKeepImport => '使用导入';

  @override
  String get importBundleMerge => '合并';

  @override
  String importBundleSuccess(int count) {
    return '成功导入 $count 部番剧';
  }

  @override
  String get importBundleNoConflicts => '未发现冲突，正在导入全部…';

  @override
  String get settingsDuplicateCheck => '检查重复';

  @override
  String get settingsDuplicateCheckDesc => '查找并合并重复的番剧记录';

  @override
  String get duplicateCheckTitle => '重复检查';

  @override
  String get duplicateCheckEmpty => '未发现重复';

  @override
  String duplicateCheckFound(int count) {
    return '发现 $count 组重复';
  }

  @override
  String get duplicateReasonSameId => '相同 ID';

  @override
  String get duplicateReasonSameUrl => '相同链接';

  @override
  String get duplicateReasonSameTitleSeason => '相同标题/季度';

  @override
  String duplicateGroupLabel(int index, int total, String reason) {
    return '第 $index/$total 组: $reason';
  }

  @override
  String get duplicateKeepFirst => '保留此项';

  @override
  String get duplicateMergeAll => '全部合并到此';

  @override
  String get duplicateDeleteOthers => '删除其他项';

  @override
  String get duplicateResolved => '重复已成功解决';

  @override
  String get duplicateResolveConfirm => '解决此重复组？';

  @override
  String get addAnimeCreate => '新建番剧';

  @override
  String get addAnimeImport => '从文件导入';

  @override
  String get exportAsZip => '导出为 ZIP';

  @override
  String get exportAsZipDesc => '完整数据压缩包（番剧数据 + 封面图片），用于备份或迁移';

  @override
  String get exportAsMarkdown => '导出为 Markdown';

  @override
  String get exportAsMarkdownDesc => '按开播时间排列的番剧列表及观看状态，用于 LLM 个性化学习';

  @override
  String get trayShow => '显示';

  @override
  String get trayQuit => '退出';

  @override
  String get settingsMinimizeToTray => '最小化到托盘';

  @override
  String get settingsCloseToTray => '关闭到托盘';

  @override
  String get settingsAutoStart => '开机自启';

  @override
  String get settingsApiServer => 'API 服务器设置';

  @override
  String get settingsApiEnabled => '本地 API 服务器';

  @override
  String get settingsApiListenAddress => '监听地址';

  @override
  String get settingsApiPort => '端口';

  @override
  String get settingsApiUsername => '用户名';

  @override
  String get settingsApiPassword => '密码';

  @override
  String settingsApiRunning(int port) {
    return '运行中，端口 $port';
  }

  @override
  String get settingsApiStopped => '已停止';

  @override
  String get settingsApiNeedCredentials => '监听非 localhost 时需设置用户名和密码';

  @override
  String get settingsApiRestart => '重启服务器';

  @override
  String settingsApiRestarted(int port) {
    return 'API 服务器已在端口 $port 重启';
  }

  @override
  String get kanaTitle => '五十音速查';

  @override
  String get kanaScriptHiragana => '平假名';

  @override
  String get kanaScriptKatakana => '片假名';

  @override
  String get kanaSearchHint => '搜索假名或罗马音…';

  @override
  String kanaSearchResults(int count) {
    return '匹配 ($count)';
  }

  @override
  String get kanaNoMatches => '没有匹配的假名';

  @override
  String get kanaBasicSection => '清音五十音';

  @override
  String get kanaVoicedSection => '浊音 / 半浊音';

  @override
  String get kanaYoonSection => '拗音';

  @override
  String get kanaRulesSection => '发音规则';

  @override
  String get kanaRuleMoraTitle => '一个假名一拍';

  @override
  String get kanaRuleMoraBody => '每个假名占一个 mora。像 ka-ki-ku-ke-ko 一样保持均匀节奏。';

  @override
  String get kanaRuleVowelsTitle => '元音稳定';

  @override
  String get kanaRuleVowelsBody => 'a, i, u, e, o 要短而清楚，不像英语弱读元音那样被吞掉。';

  @override
  String get kanaRuleDakutenTitle => '浊音与半浊音';

  @override
  String get kanaRuleDakutenBody => '゛让辅音浊化: k 变 g，s 变 z，t 变 d，h 变 b。゜让 h 变 p。';

  @override
  String get kanaRuleYoonTitle => '拗音组合';

  @override
  String get kanaRuleYoonBody => '小写 ゃ/ゅ/ょ 与 i 段假名合并: き + ゃ = きゃ kya。';

  @override
  String get kanaRuleSokuonTitle => '促音';

  @override
  String get kanaRuleSokuonBody => '小写 っ/ッ 表示下一个辅音前有短暂停顿，并双写辅音，如 まって matte。';

  @override
  String get kanaRuleLongVowelsTitle => '长音';

  @override
  String get kanaRuleLongVowelsBody => 'ー 延长片假名音。平假名里 おう 常读长 o，えい 常读长 e。';

  @override
  String get kanaRuleNTitle => 'ん / ン';

  @override
  String get kanaRuleNBody => '通常读 n；在 m, b, p 前接近 m，在 k, g 前会变成较轻的鼻音。';

  @override
  String get statsShareStatusTitle => '包含的状态';

  @override
  String get statsShareStatusHint => '选择要包含的观看状态';

  @override
  String get statsShareLimitTitle => '大量图片分享';

  @override
  String statsShareLimitWarning(int count) {
    return '共 $count 部，生成可能耗时较长。';
  }

  @override
  String get statsShareLimitEnable => '设置条目上限';

  @override
  String get statsShareLimitCount => '上限';

  @override
  String get statsShareLimitPriority => '优先顺序';

  @override
  String get statsSharePriorityRecent => '时间近（首播日）';

  @override
  String get statsSharePriorityOldest => '时间远（首播日）';

  @override
  String get statsShareGenerating => '正在生成图片，可能耗时较长…';

  @override
  String statsShareGeneratingProgress(int done, int total) {
    return '加载封面: $done/$total';
  }

  @override
  String statsShareTruncated(int shown, int total) {
    return '$shown/$total 部（已截断）';
  }

  @override
  String get settingsDesktop => '桌面';

  @override
  String get undo => '撤销';

  @override
  String get backupModuleRecommendations => '推荐';

  @override
  String get recommendationsRefresh => '换一批';

  @override
  String recommendationsRefreshed(int count) {
    return '已将 $count 项移入垃圾箱';
  }

  @override
  String get recommendationsTrash => '垃圾箱';

  @override
  String get recommendationsTrashEmpty => '垃圾箱是空的。标记为不感兴趣，或刷新时略过的推荐会放在这里。';

  @override
  String get recommendationsRestore => '恢复';

  @override
  String get recommendationsRestoreAll => '全部恢复';

  @override
  String recommendationsTrashedOn(String date) {
    return '$date 移入';
  }

  @override
  String get recommendationsTrashSequels => '番剧库里还没有的续作';

  @override
  String get recommendationsPin => '钉选';

  @override
  String get recommendationsUnpin => '取消钉选';

  @override
  String get relatedTitle => '相关推荐';

  @override
  String get relatedEmpty => '番剧库里暂时没有相关的作品。';

  @override
  String get relatedRefresh => '换一批';

  @override
  String relatedTrashTitle(String title) {
    return '垃圾箱 · $title';
  }

  @override
  String reasonSharedCategories(String categories) {
    return '同为$categories';
  }

  @override
  String reasonSharedStudio(String studio) {
    return '同为 $studio 制作';
  }

  @override
  String get reasonRelatedByDatabase => '数据库中的关联作品';

  @override
  String get reasonSharedTitle => '标题相近';

  @override
  String get manageViewQuarter => '按季度查看';

  @override
  String get manageViewSeries => '按系列查看';

  @override
  String get manageSeriesSort => '系列排序';

  @override
  String get manageSeriesSortLatest => '最新首播在前';

  @override
  String get manageSeriesSortTitle => '标题';

  @override
  String get manageSeriesSortModified => '最近编辑';

  @override
  String manageSeriesMembers(int count, int completed) {
    return '$count 部 · 已看完 $completed 部';
  }

  @override
  String get episodeMappingHelp => '请确认当前季及其真实起始集数。缺集应保留缺口。';

  @override
  String get episodeSourceChanged => '观看来源已变更，请重新打开此页面。';

  @override
  String episodeMappedLabel(Object local, Object site) {
    return '本地第 $local 集／站点第 $site 集';
  }

  @override
  String get episodeUncertain => '需要确认本季范围或起始集数';

  @override
  String get episodeChoose => '选择分集页面';

  @override
  String get episodeBrowser => '在浏览器中打开';

  @override
  String get episodeLeaveUnmapped => '不对应此集';

  @override
  String get episodeWebPlayer => '网页播放器';

  @override
  String get episodeSpecials => '特别篇与其他页面';

  @override
  String get episodeFirst => '本季在站点的起始集数';

  @override
  String get episodePlaybackFailed => '暂时无法播放，请尝试网页播放器或在浏览器中打开本集。';

  @override
  String get episodeIncomplete => '目录不完整，请刷新重试。当前找到的最小集数不一定是本季首集。';

  @override
  String get episodeAuto => '自动识别';

  @override
  String get episodeMissing => '未找到对应分集';

  @override
  String get episodeMappingTitle => '集数对应';

  @override
  String get episodeDirectoryFailed => '分集目录刷新失败，仍可使用已保存的链接。';

  @override
  String get episodeGroup => '季／标题范围';

  @override
  String get episodeInvalidRange => '请输入正整数起始集数，末集不能小于起始集数。';

  @override
  String get episodeCollection => '打开合集';

  @override
  String get episodeReset => '恢复自动对应';

  @override
  String get episodeLast => '本季在站点的末集（可选）';

  @override
  String get episodeNoOverride => '使用自动对应';

  @override
  String get episodeRefresh => '刷新分集目录';

  @override
  String episodeResume(String time) {
    return '续播 $time';
  }

  @override
  String episodeResumedFrom(String time) {
    return '已从 $time 继续播放';
  }

  @override
  String get episodeStartOver => '从头播放';

  @override
  String get episodePlay => '播放';

  @override
  String get episodePause => '暂停';

  @override
  String get episodeSeekBack => '后退 5 秒';

  @override
  String get episodeSeekForward => '前进 5 秒';

  @override
  String get episodeSpeed => '播放速度';

  @override
  String get episodeFullscreen => '全屏';

  @override
  String get episodeExitFullscreen => '退出全屏';

  @override
  String get backupModulePlayback => '播放进度';

  @override
  String get backupModuleProfile => '个人资料';

  @override
  String get backupModuleMediaSources => '媒体来源';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileName => '名称';

  @override
  String get profileNamePlaceholder => '设置你的名称';

  @override
  String get profileEditHint => '名称和头像会在你的设备间同步';

  @override
  String get profileChangeAvatar => '选择头像';

  @override
  String get profileRemoveAvatar => '移除';

  @override
  String get profileAvatarError => '无法使用此图片';

  @override
  String get profileOpenSettings => '个人资料与设置';

  @override
  String get profileAdjustAvatar => '调整头像';

  @override
  String get profileAvatarRotate => '旋转';

  @override
  String get profileAvatarReset => '重置';

  @override
  String get profileAvatarEditorHint => '拖动以移动，双指缩放或滚动鼠标滚轮以缩放。';

  @override
  String get aiGpuTitle => '本地模型使用 GPU';

  @override
  String get aiGpuDescription => '在支持的设备上更快。如果 GPU 无法加载或运行模型，会自动改用 CPU，并记住这一点。';

  @override
  String get aiGpuUnavailable => '此设备没有经过验证的 GPU 支持，本地模型在 CPU 上运行。';

  @override
  String get aiDiagnosticsCopy => '复制';

  @override
  String get aiDiagnosticsCopied => '已复制技术详情';

  @override
  String get aiDiagnosticsNotIncluded => '此版本未包含';

  @override
  String get aiCustomModelAdd => '添加自定义模型';

  @override
  String get aiCustomModelRepository => 'Hugging Face 仓库';

  @override
  String get aiCustomModelRepositoryHint => 'owner/name 或 huggingface.co 链接';

  @override
  String get aiCustomModelList => '列出文件';

  @override
  String get aiCustomModelNoFiles => '这个仓库没有 GGUF 文件。';

  @override
  String get aiCustomModelSplit => '分成多个文件——不支持';

  @override
  String aiCustomModelListFailed(String reason) {
    return '无法列出这个仓库（$reason）';
  }

  @override
  String get aiCustomModelWarningTitle => '未经验证的模型';

  @override
  String get aiCustomModelWarningBody =>
      '这个模型没有在本应用中测试过。它可能无法加载、运行缓慢或内存不足，回答也可能质量差或出错。';

  @override
  String aiCustomModelArchSupported(String architecture) {
    return '架构：$architecture——内置 llama.cpp 支持';
  }

  @override
  String aiCustomModelArchUnsupported(String architecture) {
    return '架构：$architecture——内置 llama.cpp 不支持，很可能无法加载';
  }

  @override
  String get aiCustomModelArchUnknown => '架构：未知——无法读取文件头';

  @override
  String aiCustomModelStorage(String size) {
    return '需要约 $size 存储空间，运行时也需要差不多同样多的可用内存';
  }

  @override
  String aiCustomModelLicense(String license) {
    return '许可证：$license。遵守许可证由你自行负责。';
  }

  @override
  String get aiCustomModelLicenseUnknown => '许可证：未注明。请自行确认。';

  @override
  String get aiCustomModelAccept => '我了解这个模型不受支持';

  @override
  String get aiCustomModelBadge => '未验证';

  @override
  String get aiCustomModelRemove => '从列表中移除';

  @override
  String get aiModelRename => '重命名';

  @override
  String get aiModelAliasHint => '留空则使用自动生成的名称';

  @override
  String get aiModelSave => '保存';

  @override
  String get aiOnlineAddTitle => '添加在线来源';

  @override
  String get aiOnlineSearch => '搜索';

  @override
  String get aiOnlineEndpointChoice => '服务端点';

  @override
  String get aiOnlineCustomEndpoint => '其他地址';

  @override
  String get aiOnlineDocs => '文档';

  @override
  String get aiOnlineModels => '模型';

  @override
  String get aiOnlineNoModels => '还没有模型。获取该来源的模型列表，或手动添加模型 ID。';

  @override
  String get aiOnlineFetchModels => '获取模型';

  @override
  String aiOnlineFetchFailed(String detail) {
    return '无法获取该来源的模型列表（$detail）';
  }

  @override
  String get aiOnlineFromCatalog => '改为显示内置目录中的模型，该来源不一定全部提供。';

  @override
  String get aiOnlineAddModelId => '添加模型 ID';

  @override
  String get aiOnlineModelIdHint => '例如 gpt-4o-mini';

  @override
  String get aiOnlineAlias => '名称';

  @override
  String get aiOnlineAliasHint => '留空则使用自动生成的名称';

  @override
  String aiOnlineOriginalId(String id) {
    return '模型 ID：$id';
  }

  @override
  String get aiOnlineShowAll => '同时显示非对话模型';

  @override
  String aiOnlineContext(String size) {
    return '上下文 $size';
  }

  @override
  String get aiOnlineSelectModels => '选择模型';

  @override
  String get aiOnlineDone => '完成';

  @override
  String get aiOnlineRemoveModel => '移除模型';

  @override
  String get aiOnlineLocalServer => '运行在你自己的设备上';

  @override
  String get widgetToWatch => '集待看';

  @override
  String get widgetToday => '今日';

  @override
  String get widgetCaughtUp => '已全部看完';

  @override
  String get widgetNoUpdatesToday => '今日无更新';

  @override
  String get widgetNext => '接下来';

  @override
  String widgetEpisode(String number) {
    return '第$number集';
  }

  @override
  String widgetSeriesCount(String count) {
    return '$count 部';
  }

  @override
  String get settingsWidgets => '桌面小组件';

  @override
  String get settingsWidgetTextSize => '小组件字号';

  @override
  String get settingsWidgetTextSizeDesc => '下方为预览；桌面上的小组件会在几秒内更新。';

  @override
  String get settingsWidgetsDesc => '分别设置各小组件的字号，并附预览';

  @override
  String get settingsWidgetLarge => '大号小组件';

  @override
  String get settingsWidgetStrip => '横条小组件';

  @override
  String get aiSettingsEntryDesc => 'AI 来源、模型与技术详情';

  @override
  String get episodeOpenExternal => '用外部播放器打开';

  @override
  String get manageDownloadsTooltip => '下载任务';

  @override
  String get manageMediaLibraryTooltip => '媒体库与整理';

  @override
  String get manageViewAndFilters => '视图与筛选';

  @override
  String get manageFilters => '筛选';

  @override
  String get manageFiltersAndSort => '筛选与排序';

  @override
  String get manageViewMode => '显示方式';

  @override
  String get manageViewQuarterShort => '季度';

  @override
  String get manageViewSeriesShort => '系列';

  @override
  String get manageClearFilters => '清除筛选';

  @override
  String get manageClearSearch => '清除搜索';

  @override
  String get manageDone => '完成';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get aiLocalPrivacyPolicy =>
      '本機 AI 模型：您可以主動從 Hugging Face 下載 Qwen3.5 0.8B/2B 或 Gemma 4 E2B（4 位元），也可以在確認警告後從 Hugging Face 儲存庫選擇一個 GGUF 模型。列出儲存庫、讀取檔案開頭和下載時，Hugging Face 會得知您的 IP 位址，但不會收到應用程式記錄。檔案依固定到儲存庫提交的 SHA-256 驗證，僅保留在本裝置，不進入同步、備份或 ZIP 匯出。推論在本裝置的處理器上執行，只有您開啟時才使用 GPU，不會把提示傳送到伺服器。刪除檔案不影響已產生的內容。模型從不自動下載。';

  @override
  String get aiOnlineSources => '線上 AI 來源';

  @override
  String get aiOnlineEmpty => '尚未設定線上來源';

  @override
  String get aiOnlineAdd => '新增來源';

  @override
  String get aiOnlineRemoveBody => '移除此來源及本裝置儲存的 API 金鑰？';

  @override
  String get aiOnlineName => '名稱';

  @override
  String get aiOnlineModel => '模型 ID';

  @override
  String get aiOnlineSave => '儲存';

  @override
  String get aiOnlineInvalidEndpoint => '請輸入完整的 HTTP 或 HTTPS 網址';

  @override
  String get aiOnlineTestSuccess => '連線成功';

  @override
  String get aiOnlineTestFailed => '連線失敗';

  @override
  String get aiOnlinePrivacyTitle => '線上 AI 隱私提醒';

  @override
  String get aiOnlineRecipient => '接收伺服器';

  @override
  String get aiOnlineSentData =>
      '分類提示詞可能包含動畫標題、標籤、描述與您的分類名稱。推薦可能包含已看或喜歡的動畫標題及候選標題。僅在選擇該來源後向提供者傳送這些提示詞。';

  @override
  String get aiOnlineKeyLocal => 'API 金鑰僅以明文儲存在本裝置，不進入 WebDAV 同步、備份或 ZIP 匯出。';

  @override
  String get aiOnlineSelectedOnly => '僅在您明確選擇此來源時使用線上 AI，絕不作為自動備援。HTTP 連線不加密。';

  @override
  String get aiOnlineEndpoint => 'API 網址';

  @override
  String get aiOnlineShowKey => '顯示金鑰';

  @override
  String get aiOnlineHideKey => '隱藏金鑰';

  @override
  String get aiOnlineSavedKey => '金鑰已儲存在本裝置';

  @override
  String get aiOnlineTest => '測試連線';

  @override
  String get webdavPrivacyTitle => 'WebDAV 隱私提醒';

  @override
  String get webdavPrivacyIntro => '啟用同步前，請了解將傳送的資料。';

  @override
  String get webdavPrivacyData => '同步的資料';

  @override
  String get webdavPrivacyOptional => '引用的圖片';

  @override
  String get webdavPrivacyDestination => '您設定的伺服器';

  @override
  String get webdavPrivacyEncryption => '伺服器上的儲存';

  @override
  String get webdavPrivacyTransport => '連線安全';

  @override
  String get webdavPrivacyHttps => 'HTTPS 加密傳輸中的資料，但伺服器管理員仍可讀取儲存的資料。';

  @override
  String get webdavPrivacyHttp => 'HTTP 不加密連線，資料和憑證可能洩漏；僅使用私人網路不代表已加密。';

  @override
  String get webdavPrivacyNoThirdParties => '同步僅向您設定的 WebDAV 伺服器傳送資料。';

  @override
  String get webdavPrivacyConfirm => '我已了解，繼續';

  @override
  String get webdavPrivacyInventory => '動畫庫、分類、歷史和個人資料';

  @override
  String get webdavPrivacyImages => '引用的照片與個人頭像';

  @override
  String get webdavPrivacyPlaintext => 'JSON 記錄和圖片沒有應用層加密。伺服器存取權限決定誰能讀取它們。';

  @override
  String get webdavPrivacyPaused => '同步已暫停，請在本裝置上檢視並確認隱私提醒。';

  @override
  String get webdavPrivacyReview => '檢視提醒';

  @override
  String get aiSourceTitle => 'AI 來源與模型';

  @override
  String get aiSourceAuto => '自動（系統 AI）';

  @override
  String get aiSourceSystem => '系統 AI';

  @override
  String get aiSourceNeedsPreparation => '使用前請準備模型';

  @override
  String get aiLocalModels => '本機模型';

  @override
  String get aiModelInstalled => '已安裝';

  @override
  String get aiModelDownloading => '正在下載';

  @override
  String get aiModelVerifying => '正在驗證';

  @override
  String get aiModelFailed => '模型操作失敗。請檢查儲存空間和連線後重試。';

  @override
  String get aiModelNotInstalled => '未安裝';

  @override
  String get aiModelVerify => '驗證';

  @override
  String get aiModelRemove => '移除模型檔案';

  @override
  String get aiModelRemoveBody => '僅移除已下載的模型檔案，模型記錄和生成歷史會保留。';

  @override
  String get aiSourceClearBody => 'AI 來源已變更。是否清除之前來源生成的內容？選擇保留會保留現有內容。';

  @override
  String get aiSourceKeep => '保留現有內容';

  @override
  String get aiActionCancel => '取消';

  @override
  String get appTitle => 'MyAnime!!!!!';

  @override
  String get navHome => '首頁';

  @override
  String get navManage => '管理';

  @override
  String get navStats => '統計';

  @override
  String get navKana => '五十音';

  @override
  String get navSettings => '設定';

  @override
  String homeAiringOn(String date) {
    return '$date 播出';
  }

  @override
  String homeUnwatched(int animeCount, int episodeCount) {
    return '未看番劇 $animeCount 部，$episodeCount 話';
  }

  @override
  String get homeEmpty => '還沒有番劇，新增一部開始追番吧！';

  @override
  String get homeCalendarTimeNoteJst => '日曆日期使用日本時間（UTC+9）';

  @override
  String get homeCalendarTimeNoteLocal => '日曆日期使用裝置本地時間；番劇播出時間仍按日本時間計算';

  @override
  String get calendarFormatMonth => '月檢視';

  @override
  String get calendarFormatTwoWeeks => '兩週';

  @override
  String get calendarFormatWeek => '週';

  @override
  String get animeTitle => '標題';

  @override
  String get animeTitleJa => '日文標題';

  @override
  String get animeSeason => '季度';

  @override
  String get animeStartEp => '起始集';

  @override
  String get animeEndEp => '結束集';

  @override
  String get animeType => '類型';

  @override
  String get animeTypeAuto => '自動';

  @override
  String get animeTypeSingleCour => '單季';

  @override
  String get animeTypeHalfYear => '半年番';

  @override
  String get animeTypeFullYear => '年番';

  @override
  String get animeTypeLongRunning => '長期連載';

  @override
  String get animeTypeAllAtOnce => '一次放出';

  @override
  String get animeAirDay => '播出日';

  @override
  String get animeAirTime => '播出時間';

  @override
  String get animeAirTimeHelper => '日本時間，支援25:00格式';

  @override
  String get animeFirstAirDate => '首播日期';

  @override
  String get animeNotes => '備註';

  @override
  String get animeWatchUrl => '觀看連結';

  @override
  String get animeInfoUrl => '資訊連結';

  @override
  String get animeOpenUrl => '觀看';

  @override
  String get animeOpenInfoUrl => '資訊';

  @override
  String get animeRating => '評分';

  @override
  String get animeRatingOverall => '綜合';

  @override
  String get animeRatingVisual => '畫面/演出';

  @override
  String get animeRatingStory => '劇情';

  @override
  String get animeRatingCharacter => '角色';

  @override
  String get animeRatingMusic => '音樂/音效';

  @override
  String get animeRatingEnjoyment => '觀感/推薦度';

  @override
  String get animeRatingAutoHint => '可選，0-10分；綜合評分可由子項自動平均。';

  @override
  String get animeRatingOverallHelper => '留空時按子項平均計算';

  @override
  String get animeRatingInvalid => '請輸入0到10之間的評分';

  @override
  String get animeRatingManualOverall => '手動綜合評分';

  @override
  String get animeRatingAutoOverall => '綜合評分由子項平均計算';

  @override
  String get animeLocalArchive => '本機存檔';

  @override
  String get animeLocalArchiveHint => '選填。是否保留了本機下載資源。';

  @override
  String get animeLocalArchiveArchived => '已下載到本機';

  @override
  String get animeLocalArchiveNone => '未下載';

  @override
  String get animeArchiveSource => '片源';

  @override
  String get animeArchiveResolution => '解析度';

  @override
  String get animeArchiveOther => '其他';

  @override
  String get animeArchiveCopies => '存檔份數';

  @override
  String get animeArchiveCopiesInvalid => '請輸入正整數';

  @override
  String animeArchiveCopiesValue(int count) {
    return '×$count';
  }

  @override
  String get animeArchiveLocation => '資料倉庫代碼或位置';

  @override
  String get animeArchiveLocationHint => '例如 NAS-01、HDD-C3';

  @override
  String get searchAnimeInfo => '搜尋番劇資訊';

  @override
  String get searchHint => '輸入標題搜尋…';

  @override
  String get searchButton => '搜尋';

  @override
  String get searchNoResults => '未找到結果';

  @override
  String searchCoverFetchFailed(String error) {
    return '封面取得失敗: $error';
  }

  @override
  String get searchCoverImage => '封面圖';

  @override
  String get searchFetchCover => '獲取';

  @override
  String get searchCurrent => '當前';

  @override
  String get searchFetched => '獲取到';

  @override
  String get searchApply => '套用';

  @override
  String get searchSort => '排序';

  @override
  String get searchSortRelevance => '相關度';

  @override
  String get searchSortAirDate => '首播日期';

  @override
  String get searchSortEpisodes => '集數';

  @override
  String get searchSortSource => '來源';

  @override
  String get searchFilter => '過濾';

  @override
  String get searchFilterSources => '來源';

  @override
  String get searchFilterWithCover => '僅顯示有封面的結果';

  @override
  String get searchFilterWithAirDate => '僅顯示有播出日期的結果';

  @override
  String get searchFilterReset => '重設過濾條件';

  @override
  String get searchGroupBySource => '依來源分組';

  @override
  String searchResultCount(int shown, int total) {
    return '共 $total 筆，顯示 $shown 筆';
  }

  @override
  String get searchNoMatchingResults => '沒有符合目前過濾條件的結果';

  @override
  String get searchDetailsTitle => '結果詳情';

  @override
  String get searchAllTitles => '全部名稱';

  @override
  String get searchDetailsHint => '長按結果可檢視完整名稱與詳細資訊';

  @override
  String get searchExternalMeta => '資料庫資訊';

  @override
  String searchExternalMetaValue(int count, String source) {
    return '來自 $source 的 $count 項資訊';
  }

  @override
  String searchProgressRound1(int done, int total) {
    return '正在搜尋來源 $done / $total…';
  }

  @override
  String searchProgressRound2(int done, int total) {
    return '跨語言補搜 $done / $total…';
  }

  @override
  String get searchSourceFailed => '失敗';

  @override
  String searchSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 筆',
      zero: '無結果',
    );
    return '$_temp0';
  }

  @override
  String get animeStudios => '製作公司';

  @override
  String get animeGenres => '類型標籤';

  @override
  String get animeFormat => '作品形式';

  @override
  String get animeStatus => '播出狀態';

  @override
  String get animeDuration => '單集時長';

  @override
  String animeDurationValue(int minutes) {
    return '$minutes 分鐘/集';
  }

  @override
  String get animeEndDate => '完結日期';

  @override
  String get animeAlternateTitles => '別名';

  @override
  String get animeExternalMeta => '資料庫資訊';

  @override
  String get animeExternalRatings => '外部評分';

  @override
  String animeExternalVotes(int votes) {
    return '$votes 人評分';
  }

  @override
  String animeExternalRank(int rank) {
    return '排名 #$rank';
  }

  @override
  String get animeRefreshMeta => '重新整理資料庫資訊';

  @override
  String get animeRefreshMetaDone => '資料庫資訊已更新';

  @override
  String animeRefreshMetaFailed(String error) {
    return '重新整理失敗：$error';
  }

  @override
  String get animeRefreshMetaNone => '沒有可用於重新整理的來源頁面';

  @override
  String animeRefreshedAt(String date) {
    return '更新於 $date';
  }

  @override
  String get metaUpdatesTitle => '可用更新';

  @override
  String get metaUpdatesTooltip => '可用更新';

  @override
  String get metaUpdatesEmpty => '暫無可用更新';

  @override
  String get metaUpdatesEmptyHint => '資料不全的記錄會在背景自動尋找。';

  @override
  String metaUpdatesCount(int count) {
    return '$count 筆可用';
  }

  @override
  String get metaUpdatesApply => '套用';

  @override
  String get metaUpdatesDismiss => '忽略';

  @override
  String get metaUpdatesApplyPage => '更新本頁';

  @override
  String get metaUpdatesApplyAll => '全部更新';

  @override
  String get metaUpdatesConfirmTitle => '確認更新';

  @override
  String metaUpdatesConfirmPage(int count) {
    return '套用本頁的 $count 筆更新？';
  }

  @override
  String metaUpdatesConfirmAll(int count) {
    return '套用全部 $count 筆更新？';
  }

  @override
  String metaUpdatesConfirmAgain(int count) {
    return '這會一次修改 $count 筆記錄，確定套用？';
  }

  @override
  String metaUpdatesApplied(int count) {
    return '已更新 $count 筆記錄';
  }

  @override
  String get metaUpdatesManualPick => '需要手動選擇';

  @override
  String get metaUpdatesManualPickHint => '沒有足夠可靠的比對結果，請開啟該記錄手動搜尋。';

  @override
  String metaUpdatesExcludedManual(int count) {
    return '已排除 $count 筆需要手動選擇的記錄';
  }

  @override
  String get metaUpdatesCurrent => '目前';

  @override
  String get metaUpdatesProposed => '更新為';

  @override
  String get metaUpdatesEmptyValue => '（空）';

  @override
  String metaUpdatesFrom(String source) {
    return '來自 $source';
  }

  @override
  String metaUpdatesMatch(int percent) {
    return '相符度 $percent%';
  }

  @override
  String get metaUpdatesNothingSelected => '請至少選擇一個欄位';

  @override
  String get metaUpdatesScan => '檢查更新';

  @override
  String get metaUpdatesScanStop => '停止檢查';

  @override
  String metaUpdatesScanProgress(int done, int total) {
    return '已檢查 $done / $total';
  }

  @override
  String metaUpdatesScanFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已找到 $count 項',
      zero: '暫未發現',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '檢查完成，找到 $count 項可用更新',
      zero: '檢查完成，未發現可用更新',
    );
    return '$_temp0';
  }

  @override
  String metaUpdatesScanCancelled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已停止檢查，找到 $count 項可用更新',
      zero: '已停止檢查，未發現可用更新',
    );
    return '$_temp0';
  }

  @override
  String get metaUpdatesScanUpToDate => '所有資料都已是最新';

  @override
  String get metaUpdatesScanOffline => '目前沒有網路連線';

  @override
  String get metaUpdatesManualSearch => '手動搜尋';

  @override
  String get settingsMetaAutoUpdate => '背景更新資料庫資訊';

  @override
  String get settingsMetaAutoUpdateDesc =>
      '應用程式開啟時，自動重新整理已儲存的資料庫資訊，並為資料不全的記錄尋找線上資料。';

  @override
  String get settingsMetaPolicyOff => '關閉';

  @override
  String get settingsMetaPolicyNoCellular => '不使用行動數據';

  @override
  String get settingsMetaPolicyAlways => '任何網路';

  @override
  String get settingsMetaPolicyHint => '只能辨識連線類型，無法判斷是否計費——手機熱點同樣會被辨識為 Wi-Fi。';

  @override
  String get settingsMetaPrefetchCovers => '預先下載封面圖';

  @override
  String get settingsMetaPrefetchCoversDesc => '預設關閉。封面是這份快取中唯一的大型資料，其餘皆為純文字。';

  @override
  String get copyAction => '複製';

  @override
  String get copiedToClipboard => '已複製到剪貼簿';

  @override
  String get animeEpisodes => '集';

  @override
  String get animeEpisodeList => '劇集列表';

  @override
  String animeEpisodeShort(int ep) {
    return '第$ep集';
  }

  @override
  String get animeAdd => '新增番劇';

  @override
  String get animeEdit => '編輯番劇';

  @override
  String get animeSearchHint => '搜尋番劇…';

  @override
  String get animeNoResults => '本季暫無番劇';

  @override
  String get animeFieldRequired => '必填';

  @override
  String animeMissingFields(String fields) {
    return '請填寫以下欄位：$fields';
  }

  @override
  String get animeWatched => '已看';

  @override
  String get animeUnwatched => '未看';

  @override
  String get animeSkipped => '跳過';

  @override
  String get animeShiftForward => '向前移動一週（本集及之後）';

  @override
  String get animeShiftBackward => '向後移動一週（本集及之後）';

  @override
  String get animeMarkAllWatched => '全部已看';

  @override
  String get animeMarkAllUnwatched => '全部取消';

  @override
  String get animeResetSchedule => '重設日程';

  @override
  String get animeResetScheduleConfirm => '將所有集數的日期調整重設為按首播日期計算的原始日程？';

  @override
  String get animeAbandon => '放棄番劇';

  @override
  String get animeResume => '繼續追番';

  @override
  String get animePrevSeason => '上一季';

  @override
  String get animeNextSeason => '下一季';

  @override
  String get seriesTitle => '系列';

  @override
  String get seriesAuto => '自動歸入';

  @override
  String get seriesCurated => '手動關聯的系列';

  @override
  String get seriesManage => '管理系列…';

  @override
  String get seriesLinkTo => '關聯到系列…';

  @override
  String get seriesAddNext => '新增下一季';

  @override
  String get seriesRemove => '移出系列';

  @override
  String get seriesLetAppDecide => '交給應用程式自動判斷';

  @override
  String get seriesSearchHint => '在番劇庫中搜尋';

  @override
  String get seriesSuggestions => '建議';

  @override
  String get seriesMembers => '本系列';

  @override
  String get seriesNoMatches => '沒有符合的番劇';

  @override
  String get seriesSaveOrder => '儲存順序';

  @override
  String get syncSeriesLinked => '系列：手動關聯';

  @override
  String get syncSeriesStandalone => '系列：獨立（不歸入系列）';

  @override
  String get syncSeriesAuto => '系列：自動';

  @override
  String get recommendationsTitle => '接下來看什麼';

  @override
  String get recommendationsEmpty => '暫時沒有可推薦的番劇。新增還沒開始看的番劇，或看完一季後會推薦下一季。';

  @override
  String get recommendationsNotInterested => '不感興趣';

  @override
  String get recommendationsNotInLibrary => '番劇庫裡還沒有';

  @override
  String reasonNextAfter(String title) {
    return '《$title》的下一部';
  }

  @override
  String reasonLikeCategories(String categories) {
    return '與你評分高的作品相似：$categories';
  }

  @override
  String reasonSameStudio(String title) {
    return '與《$title》同一製作公司';
  }

  @override
  String get reasonCatchUp => '有新的集數待補';

  @override
  String get settingsRecommendations => '推薦';

  @override
  String get settingsRecommendationsDesc =>
      '從你自己的番劇庫中推薦接下來看什麼。「不感興趣」只在本裝置上隱藏該推薦。';

  @override
  String syncCategories(String list) {
    return '分類：$list';
  }

  @override
  String get syncCategoriesAuto => '分類：自動';

  @override
  String get categoryAction => '動作';

  @override
  String get categoryAdventure => '冒險';

  @override
  String get categoryComedy => '喜劇';

  @override
  String get categoryDrama => '劇情';

  @override
  String get categoryRomance => '戀愛';

  @override
  String get categorySliceOfLife => '日常';

  @override
  String get categoryFantasy => '奇幻';

  @override
  String get categoryIsekai => '異世界';

  @override
  String get categorySciFi => '科幻';

  @override
  String get categoryMecha => '機戰';

  @override
  String get categoryMystery => '懸疑';

  @override
  String get categorySuspense => '驚悚';

  @override
  String get categoryHorror => '恐怖';

  @override
  String get categoryPsychological => '心理';

  @override
  String get categorySupernatural => '超自然';

  @override
  String get categorySports => '運動';

  @override
  String get categoryMusic => '音樂';

  @override
  String get categorySchool => '校園';

  @override
  String get categoryHistorical => '歷史';

  @override
  String get categoryMilitary => '軍事';

  @override
  String get categoryGourmet => '美食';

  @override
  String get categoryHealing => '治癒';

  @override
  String get categoryMagicalGirl => '魔法少女';

  @override
  String get categoriesTitle => '分類';

  @override
  String get categoriesEdit => '編輯分類';

  @override
  String get categoriesReset => '恢復自動';

  @override
  String get categoriesNone => '無分類';

  @override
  String get categoriesYours => '由你選擇';

  @override
  String get settingsAutoCategories => '自動分類';

  @override
  String get settingsAutoCategoriesDesc => '根據資料庫提供的類型標籤為每部番劇分類。你自己選的分類始終優先。';

  @override
  String get aiCategorizeNow => '立即分類';

  @override
  String aiCategorizeProgress(int pending, int total) {
    return '還有 $pending / $total 部待分類';
  }

  @override
  String get manageFilterCategory => '分類';

  @override
  String get manageFilterAllCategories => '全部分類';

  @override
  String seriesMissingSequel(String title, String source) {
    return '下一部：$title（$source）';
  }

  @override
  String get seriesMissingSequelHint => '資料庫中列出、但番劇庫裡還沒有。點按即可新增。';

  @override
  String get seriesSuggestionSpinOff => '衍生作品';

  @override
  String get seriesSuggestionAlternative => '不同版本';

  @override
  String get aiSectionTitle => '分類與推薦';

  @override
  String get aiUseOnDevice => '使用 AI 功能';

  @override
  String get aiUseOnDeviceDesc =>
      '預設關閉。使用下方選擇的 AI 來源，為資料庫沒有提供分類的番劇補上分類，為推薦寫一句簡短理由，並在統計頁面寫出簡短摘要。裝置端來源的內容不會離開本裝置；線上來源會把請求傳送給該服務商。';

  @override
  String get aiNeedsFeature => '請先開啟自動分類或推薦。';

  @override
  String get aiStatusAvailable => '可以使用';

  @override
  String get aiStatusUnavailable => '本裝置不支援';

  @override
  String get aiStatusUnreachable => '無法存取 AI 來源';

  @override
  String get aiStatusUnknown => '裝置回報了本版本無法辨識的狀態';

  @override
  String get aiStatusDownloadable => '需要下載一次';

  @override
  String get aiStatusDownloading => '正在準備模型…';

  @override
  String get aiStatusNotEnabled => 'Apple Intelligence 已關閉';

  @override
  String get aiStatusUnsupportedApple =>
      '需要支援 Apple Intelligence 的 iOS 26 或 macOS 26';

  @override
  String get aiTurnOnAppleIntelligence =>
      '請在系統設定中開啟 Apple Intelligence，然後重新檢查。';

  @override
  String get aiCheckAgain => '重新檢查';

  @override
  String get aiDownload => '下載';

  @override
  String aiDownloadedBytes(String megabytes) {
    return '已下載 $megabytes MB';
  }

  @override
  String get aiDownloadNote => '模型由 Android 下載，不是本應用程式，而且只在你點「下載」時才開始。';

  @override
  String get aiPreferFast => '使用較快的模型';

  @override
  String get aiPreferFastBody => '回答來得更快，通常也更簡短。';

  @override
  String get aiModelStorageNote => '模型屬於 Android，與使用它的其他應用程式共用，因此無法在這裡刪除。';

  @override
  String get aiModelAppleNote => '模型屬於 Apple Intelligence，由系統管理。';

  @override
  String get aiTechnicalDetails => '技術詳情';

  @override
  String aiCoreVersion(String version) {
    return 'AICore $version';
  }

  @override
  String get aiCoreMissing => '本裝置未安裝 AICore。';

  @override
  String get aiGeneratedLabel => '在本裝置上生成——可能有誤';

  @override
  String get aiInsightTitle => 'AI 洞察';

  @override
  String get aiRegenerate => '重新生成';

  @override
  String get aiInsightSkipped => '模型拒絕對這些資料發表意見。';

  @override
  String get aiGenerating => '正在思考…';

  @override
  String get aiQuotaHint => '本裝置今天的模型使用次數已達上限，請明天再試。';

  @override
  String get aiForegroundHint => '模型運作時請讓應用程式保持在前景。';

  @override
  String get aiInsightFailed => '模型這次沒能給出回答。';

  @override
  String aiGeneratedAt(String time) {
    return '生成於 $time';
  }

  @override
  String get aiOpenSettings => '設定';

  @override
  String get aiLanguageUnsupported => '裝置端模型無法使用這種語言寫作。';

  @override
  String get aiGeneratedOnlineUnknownLabel => '線上生成——可能有誤';

  @override
  String aiGeneratedOnlineLabel(String provider) {
    return '由線上來源 $provider 生成——可能有誤';
  }

  @override
  String get save => '儲存';

  @override
  String get cancel => '取消';

  @override
  String get delete => '刪除';

  @override
  String get commonDelete => '確認刪除';

  @override
  String commonDeleteConfirm(String item) {
    return '刪除「$item」？';
  }

  @override
  String get commonDontAskMinutes => '5分鐘內不再詢問';

  @override
  String get commonCancel => '取消';

  @override
  String get listColumns => '欄數';

  @override
  String get listColumnsAuto => '自動';

  @override
  String listColumnsCount(int count) {
    return '$count 欄';
  }

  @override
  String get settingsTheme => '主題';

  @override
  String get settingsThemeSystem => '跟隨系統';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageSystem => '跟隨系統';

  @override
  String get settingsHomeCalendarLayout => '首頁日曆樣式';

  @override
  String get settingsHomeCalendarLayoutLocal => '本地';

  @override
  String get settingsHomeCalendarLayoutJapanese => '日本（日月火水木金土）';

  @override
  String get settingsWeekStartDay => '每週開始於';

  @override
  String get settingsWeekStartLockedJapanese => '日本日曆固定從週日開始';

  @override
  String get settingsHomeCalendarTimeBasis => '首頁日曆時間';

  @override
  String get settingsHomeCalendarTimeBasisJst => '日本時間';

  @override
  String get settingsHomeCalendarTimeBasisLocal => '本地時間';

  @override
  String get settingsHomeCalendarTimeBasisDesc => '番劇播出時間仍按日本時間計算。';

  @override
  String get settingsReminder => '每日提醒';

  @override
  String get settingsReminderOff => '已關閉';

  @override
  String get settingsReminderTime => '提醒時間';

  @override
  String get settingsKanaTab => '五十音速查';

  @override
  String get settingsKanaTabDesc =>
      '顯示五十音分頁。如需練習假名等更多功能，請使用獨立應用程式 MyNihongo!!!!!。';

  @override
  String get settingsUiStyle => '介面風格';

  @override
  String get settingsUiStyleDesc =>
      'Expressive 使用更圓潤的形狀、更粗的標題和懸浮導覽列。Material 3 為標準外觀，使用通欄導覽列。';

  @override
  String get settingsUiStyleMaterial3 => 'Material 3';

  @override
  String get settingsUiStyleExpressive => 'Expressive';

  @override
  String get settingsNavPlacement => '導覽列位置';

  @override
  String get settingsNavPlacementDesc =>
      '全部放在底部；寬螢幕（摺疊螢幕展開、平板、桌面）時放在側邊；或全部放在側邊（手機上不建議）。';

  @override
  String get settingsNavPlacementBottom => '全部底部';

  @override
  String get settingsNavPlacementSideOnWide => '寬螢幕側邊';

  @override
  String get settingsNavPlacementSide => '全部側邊';

  @override
  String get settingsRailSide => '側邊導覽列位置';

  @override
  String get settingsRailSideDesc => '側邊導覽列顯示在視窗的哪一側。';

  @override
  String get settingsRailSideLeft => '左側';

  @override
  String get settingsRailSideRight => '右側';

  @override
  String get settingsGeneral => '一般';

  @override
  String get settingsData => '資料';

  @override
  String get settingsSelectItem => '從左側清單中選擇一項';

  @override
  String get settingsAbout => '關於';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsPrivacyPolicy => '隱私政策';

  @override
  String get settingsLicense => '授權條款 (GPLv3)';

  @override
  String get settingsLicenses => '開源授權';

  @override
  String get settingsConfirm => '確認';

  @override
  String get settingsWebDAVSync => 'WebDAV 同步';

  @override
  String get settingsWebDAVServerURL => '伺服器位址';

  @override
  String get settingsWebDAVUsername => '使用者名稱';

  @override
  String get settingsWebDAVPassword => '密碼';

  @override
  String get settingsWebDAVRemotePath => '遠端路徑';

  @override
  String get settingsWebDAVNextcloud => 'Nextcloud 預設';

  @override
  String get settingsWebDAVTestConnection => '測試連線';

  @override
  String get settingsWebDAVAutoSync => '自動同步';

  @override
  String get settingsWebDAVAutoSyncDesc => '編輯後與應用程式恢復時自動同步';

  @override
  String get settingsWebDAVSyncNow => '立即同步';

  @override
  String get settingsWebDAVSyncing => '同步中…';

  @override
  String get settingsWebDAVDisconnect => '中斷連線';

  @override
  String get settingsWebDAVConfigSaved => '設定已儲存';

  @override
  String get settingsWebDAVConfigRemoved => '設定已移除';

  @override
  String get settingsWebDAVConnectionSuccess => '連線成功';

  @override
  String get settingsWebDAVConnectionFailed => '連線失敗';

  @override
  String get settingsWebDAVSyncSuccess => '同步完成';

  @override
  String get settingsWebDAVSyncFailed => '同步失敗';

  @override
  String get settingsWebDAVAutoSyncFailed => '自動同步失敗';

  @override
  String get settingsWebDAVAutoSyncConflict => '自動同步發現衝突';

  @override
  String get settingsWebDAVLastSuccess => '上次成功同步';

  @override
  String settingsWebDAVSyncImageWarnings(int count) {
    return '同步完成，但$count張封面傳輸失敗';
  }

  @override
  String get settingsWebDAVForceUpload => '強制上傳';

  @override
  String get settingsWebDAVForceDownload => '強制下載';

  @override
  String get settingsWebDAVForceUploadConfirmTitle => '確認強制上傳？';

  @override
  String get settingsWebDAVForceUploadConfirmBody =>
      '將用本地資料與圖片覆蓋遠端內容。上次同步後遠端的變更將遺失。';

  @override
  String get settingsWebDAVForceDownloadConfirmTitle => '確認強制下載？';

  @override
  String get settingsWebDAVForceDownloadConfirmBody =>
      '將用遠端資料與圖片取代本地內容。上次同步後本地的變更將遺失。';

  @override
  String get syncPhaseConnecting => '正在連線…';

  @override
  String syncPhaseDownloadingData(String file, int current, int total) {
    return '正在下載 $file（$current/$total）';
  }

  @override
  String syncPhaseMerging(String file) {
    return '正在合併 $file…';
  }

  @override
  String syncPhaseUploadingData(String file) {
    return '正在上傳 $file…';
  }

  @override
  String syncPhaseUploadingImages(int current, int total) {
    return '正在上傳圖片（$current/$total）';
  }

  @override
  String syncPhaseDownloadingImages(int current, int total) {
    return '正在下載圖片（$current/$total）';
  }

  @override
  String get commonOk => '確定';

  @override
  String get backupTitle => '備份';

  @override
  String get backupSubtitle => '本機備份與還原點';

  @override
  String get backupIncremental => '增量備份';

  @override
  String get backupIncrementalHelp =>
      '儲存變更與引用的圖片。請完整保留 timeline-v3 資料夾，舊版應用程式無法讀取這些還原點。';

  @override
  String get backupCreate => '建立備份';

  @override
  String get backupCreated => '備份已建立';

  @override
  String get backupAutoBackup => '自動備份';

  @override
  String get backupRetention => '保留期限';

  @override
  String get backupKeepForever => '永久保留';

  @override
  String backupKeepDays(int days) {
    return '$days 天';
  }

  @override
  String backupHistory(int count) {
    return '歷史記錄 ($count)';
  }

  @override
  String get backupNoBackups => '暫無備份';

  @override
  String get backupRestore => '還原';

  @override
  String get backupRestoreConfirm => '這將使用備份覆蓋所選資料，是否繼續？';

  @override
  String get backupRestored => '備份已還原';

  @override
  String get backupRestoreFailed => '還原失敗';

  @override
  String backupRestoreMissingImages(int count) {
    return '已還原，但備份圖片儲存中缺少 $count 張圖片';
  }

  @override
  String get backupDeleteConfirm => '刪除此備份？此操作無法復原。';

  @override
  String get backupRestoreModules => '選擇要還原的模組';

  @override
  String get backupSelectAll => '全選';

  @override
  String get backupFailed => '備份失敗';

  @override
  String get backupAutoBackupDesc => '每天自動建立一次備份';

  @override
  String get backupLocalOnlyNote => '還原點只保存在本機。WebDAV 只同步目前的資料。';

  @override
  String get backupLatest => '最近備份';

  @override
  String get backupFull => '完整備份';

  @override
  String get backupProtection => '還原前保護點';

  @override
  String backupChangeCount(int count) {
    return '$count 項變更';
  }

  @override
  String get backupUnchanged => '與上次備份相比沒有變更';

  @override
  String get backupRestoreWarning => '還原會暫停自動同步，請確認資料後再開啟。';

  @override
  String get replicaTitle => 'WebDAV v2 · 增量同步';

  @override
  String get replicaIntro => '僅同步變更的記錄和圖片。切換前先檢查伺服器。';

  @override
  String get replicaConfigure => '請先儲存 WebDAV 連線，保留原來的目錄路徑。';

  @override
  String get replicaStart => '設定新版同步';

  @override
  String get replicaCheck => '檢查伺服器';

  @override
  String get replicaDisclosure =>
      '將以暫存測試檔案檢查下方目錄。確認切換後，本機使用 SQLite，保留原始檔案。舊版應用程式看不到新版的修改。伺服器能讀取同步內容，請使用 HTTPS。';

  @override
  String get replicaLocalSource => '使用本機資料，略過舊版雲端';

  @override
  String get replicaLegacySource => '預覽舊版雲端資料';

  @override
  String get replicaChoose => '此目錄還沒有新版資料庫。請選擇初始資料。若要匯入舊版雲端資料，請先暫停其他舊裝置上的編輯。';

  @override
  String get replicaJoin => '加入現有的新版資料庫';

  @override
  String get replicaInitialize => '在此建立新版資料庫';

  @override
  String get replicaReview => '檢視差異';

  @override
  String get replicaReviewHint =>
      '展開項目可比較內容。加入或匯入時預設使用雲端版本，請選取要保留的本機修改。原始檔案仍在本機。切換後自動同步預設關閉。';

  @override
  String get replicaActivate => '確認切換至新版同步';

  @override
  String get replicaReady => '本機已使用新版同步。請保持目前的伺服器、帳號和目錄。';

  @override
  String get replicaPending => '待同步變更';

  @override
  String get replicaRevision => '雲端版本';

  @override
  String get replicaConflicts => '待處理衝突';

  @override
  String get replicaLocal => '本機';

  @override
  String get replicaCloud => '雲端';

  @override
  String get replicaAbsent => '無此項目';

  @override
  String get replicaApply => '套用選擇';

  @override
  String get replicaPaused =>
      '還原後已暫停發佈。請檢查還原的資料。確認後，下次同步可將修改和刪除上傳至雲端。自動同步會保持關閉。';

  @override
  String get replicaApprove => '允許還原後同步';

  @override
  String get replicaFailure => '操作未完成。請檢查網路及可用空間後重試。';

  @override
  String get replicaAddress =>
      '請檢查 WebDAV 位址和資料夾。使用 Nextcloud 時，請從「檔案」設定複製 WebDAV 位址。';

  @override
  String get replicaLocked => '伺服器暫時鎖定了檔案。請等其他上傳完成後，在原資料夾重試。';

  @override
  String get replicaLimited => '伺服器正在限制請求頻率，請稍等幾分鐘再試。';

  @override
  String get replicaQuota => '雲端空間不足，請檢查帳號的儲存配額後重試。';

  @override
  String get replicaServer => 'WebDAV 請求失敗，請檢查伺服器和代理伺服器設定後重試。';

  @override
  String get replicaNetwork => '無法連線至伺服器，請檢查網路、WebDAV 位址和 HTTPS 憑證。';

  @override
  String get replicaUnsupported =>
      '伺服器未通過並行寫入測試。請使用支援排他建立和強 ETag 的 WebDAV 伺服器。';

  @override
  String get replicaChanged => '資料已變更或有操作尚未完成。請先完成原有同步或處理衝突，再重新開啟設定。';

  @override
  String get replicaDenied => '請檢查帳號、密碼與目錄權限。';

  @override
  String get replicaInvalid => '請核對應用程式目錄、資料格式及引用圖片。資料驗證失敗，無法啟用。';

  @override
  String get replicaReconnect => '請重新連線至原伺服器、帳號和目錄。本機新版資料仍保留。';

  @override
  String get replicaWorking => '正在處理資料…';

  @override
  String get replicaVerify => '正在核對本機資料';

  @override
  String get replicaPublish => '正在上傳並驗證資料庫';

  @override
  String get replicaInstall => '正在切換本機儲存空間';

  @override
  String get replicaRefresh => '重新整理預覽';

  @override
  String get replicaRecheck => '檢查已登記的資料庫';

  @override
  String get replicaBusy => '有其他操作正在進行。此頁已保留預覽和選擇，請等操作完成後再確認。';

  @override
  String get replicaLegacyConflict => '舊版同步仍有未處理的衝突。請關閉設定精靈，點選「立即同步」並逐項檢查衝突。';

  @override
  String get replicaLegacyUncertain =>
      '舊版有一次上傳結果尚未確認。請關閉設定精靈，使用原帳號和資料夾執行「立即同步」來核對。';

  @override
  String get replicaLocalChanged => '預覽後本機資料有變更。請重新整理預覽，再次核對後再確認。';

  @override
  String get replicaRemoteChanged => '雲端資料庫已變更。請重新檢查原資料夾，核對最新版本。';

  @override
  String get replicaLegacyBusy => '舊版雲端資料夾仍有同步鎖。請等舊裝置同步完成後再預覽。';

  @override
  String get replicaLegacyEmpty => '這裡沒有舊版雲端資料。請核對資料夾，或在確認本機資料完整後選擇使用本機資料。';

  @override
  String get replicaReconcile => '伺服器可能已登記資料庫。請保留原資料夾，重新檢查後加入現有資料庫。';

  @override
  String get replicaLocalReview =>
      '確認後會將這些記錄和圖片上傳至上方資料夾，本機切換為 SQLite。保留原始檔案，自動同步預設關閉。';

  @override
  String get replicaSource => '選擇初始資料';

  @override
  String get backupIncrementalFailed => '增量備份失敗。可先關閉「增量備份」並建立完整備份，再核對記錄與引用圖片。';

  @override
  String get replicaImages => '圖片';

  @override
  String get syncPending => '本機變更待同步';

  @override
  String get syncUncertain => '上傳結果尚未確認，下次同步會先核對雲端。';

  @override
  String get syncRetry => '下次重試';

  @override
  String get backupActionFailed => '操作未完成，請檢查儲存空間後重試。';

  @override
  String get backupModuleAnime => '動畫資料';

  @override
  String get backupCorrupt => '已損壞';

  @override
  String get backupRestoredSyncDisabled => '備份已還原。為保護還原的資料，已停用自動同步。';

  @override
  String get backupForceUploadPrompt =>
      '現在將還原的資料上傳到 WebDAV 嗎？遠端資料將被還原後的本地資料覆蓋。';

  @override
  String get backupForceUploadSkip => '暫不';

  @override
  String get backupForceUploadDone => '強制上傳完成';

  @override
  String get backupForceUploadFailed => '強制上傳失敗';

  @override
  String get exportData => '匯出資料';

  @override
  String get importData => '匯入資料';

  @override
  String get exportSuccess => '資料匯出成功';

  @override
  String get importSuccess => '資料匯入成功';

  @override
  String get importFailed => '匯入失敗';

  @override
  String get importConfirm => '這將覆蓋目前資料，確定繼續？';

  @override
  String get settingsStorageLocation => '儲存位置';

  @override
  String get settingsStoragePathHint => '輸入自訂資料儲存目錄路徑，留空使用預設位置。';

  @override
  String get settingsDirectoryPath => '目錄路徑';

  @override
  String get settingsResetDefault => '恢復預設';

  @override
  String get settingsResetDefaultLocation => '儲存位置已恢復預設';

  @override
  String get settingsStoragePathUpdated => '儲存位置已更新';

  @override
  String get dataMigration => '開啟資料目錄';

  @override
  String get dataMigrationDesc => '開啟應用程式資料夾';

  @override
  String get homeCalendarJst => '日曆日期為 JST（日本標準時間 UTC+9）';

  @override
  String get animeShare => '分享';

  @override
  String get shareCopied => '圖片已複製到剪貼簿';

  @override
  String get shareCopy => '複製';

  @override
  String get shareSaveAs => '另存為';

  @override
  String get shareSaveAll => '全部儲存';

  @override
  String sharePagesLabel(int count) {
    return '$count 頁';
  }

  @override
  String get shareSaved => '圖片已儲存';

  @override
  String get shareFailed => '分享失敗';

  @override
  String get shareUrlOptions => '包含連結';

  @override
  String get statsTitle => '統計';

  @override
  String get statsQuarter => '季度';

  @override
  String get statsYear => '年度';

  @override
  String get statsAll => '全部';

  @override
  String get statsTracked => '追番';

  @override
  String get statsCompleted => '看完';

  @override
  String get statsDropped => '放棄';

  @override
  String get statsWatching => '在追';

  @override
  String get statsNotStarted => '未開始';

  @override
  String get statsTrend => '趨勢';

  @override
  String get statsRanking => '排行';

  @override
  String get statsRankingFilters => '篩選';

  @override
  String get statsRankingTimeFilter => '時間';

  @override
  String get statsRankingTypeFilter => '類型';

  @override
  String get statsRankingAllTypes => '全部類型';

  @override
  String get statsRankingSortBy => '排序依據';

  @override
  String get statsRankingScoreSource => '評分來源';

  @override
  String get statsRankingScoreSourcePersonal => '我的評分';

  @override
  String get statsRankingScoreSourceExternal => '資料庫';

  @override
  String get statsRankingExternalSource => '資料庫來源';

  @override
  String get statsRankingExternalAverage => '所有來源平均';

  @override
  String get statsRankingDescending => '從高到低';

  @override
  String get statsRankingAscending => '從低到高';

  @override
  String get statsRankingDescShort => '降序';

  @override
  String get statsRankingAscShort => '升序';

  @override
  String get statsRankingCustomRange => '自訂範圍';

  @override
  String get statsRankingSelectYear => '選擇年度';

  @override
  String get statsRankingStartQuarter => '開始季度';

  @override
  String get statsRankingEndQuarter => '結束季度';

  @override
  String get statsRankingEmpty => '沒有符合篩選條件的已評分番劇';

  @override
  String statsRankingCount(int count) {
    return '$count 部已評分番劇';
  }

  @override
  String get manageJumpToQuarter => '跳轉到季度';

  @override
  String get manageNoSearchResults => '沒有匹配的番劇';

  @override
  String get manageFilterArchive => '本機存檔';

  @override
  String get manageFilterAll => '全部';

  @override
  String get manageFilterArchived => '已存檔';

  @override
  String get manageFilterNotArchived => '未存檔';

  @override
  String get manageOther => '其他';

  @override
  String get dayMon => '週一';

  @override
  String get dayTue => '週二';

  @override
  String get dayWed => '週三';

  @override
  String get dayThu => '週四';

  @override
  String get dayFri => '週五';

  @override
  String get daySat => '週六';

  @override
  String get daySun => '週日';

  @override
  String get seasonWinter => '冬';

  @override
  String get seasonSpring => '春';

  @override
  String get seasonSummer => '夏';

  @override
  String get seasonFall => '秋';

  @override
  String reminderAiringToday(int animeCount, int episodeCount) {
    return '今日放送 $animeCount 部番劇，$episodeCount 話';
  }

  @override
  String reminderUnwatched(int animeCount, int episodeCount) {
    return '待看 $animeCount 部番劇，$episodeCount 話';
  }

  @override
  String syncConflictTitle(String name) {
    return '同步衝突: $name';
  }

  @override
  String get syncConflictDesc => '此番劇在上次同步後在兩台裝置上均被修改。';

  @override
  String get syncLocalVersion => '本地版本:';

  @override
  String get syncRemoteVersion => '遠端版本:';

  @override
  String syncModifiedAt(String time) {
    return '修改時間: $time';
  }

  @override
  String syncEpisodeRange(int start, int end) {
    return '集數: $start〜$end';
  }

  @override
  String syncWatched(int count) {
    return '已觀看: $count';
  }

  @override
  String get syncKeepLocal => '保留本地';

  @override
  String get syncKeepRemote => '保留遠端';

  @override
  String searchEpisodesCount(int count) {
    return '$count話';
  }

  @override
  String get animeSeasonHint => '第1季';

  @override
  String get shareTypeTitle => '分享方式';

  @override
  String get shareAsImage => '分享為圖片';

  @override
  String get shareAsData => '分享為資料檔案';

  @override
  String get shareAsTxt => '匯出為 TXT（僅名稱）';

  @override
  String get statsShareTxtEmpty => '沒有可匯出的番劇';

  @override
  String get importAnimeSuccess => '番劇匯入成功';

  @override
  String get importAnimeFailed => '匯入失敗';

  @override
  String get statsShare => '分享統計';

  @override
  String statsShareSummary(String scope, int count) {
    return '$scope · $count 部番劇';
  }

  @override
  String get importBundleTitle => '匯入番劇';

  @override
  String importBundleCount(int count) {
    return '檔案中找到 $count 部番劇';
  }

  @override
  String importBundleConflictTitle(String name) {
    return '匯入衝突: $name';
  }

  @override
  String get importBundleConflictDesc => '這部番劇已存在於你的資料庫中。';

  @override
  String get importBundleLocalVersion => '本地版本:';

  @override
  String get importBundleImportedVersion => '匯入版本:';

  @override
  String get importBundleKeepLocal => '保留本地';

  @override
  String get importBundleKeepImport => '使用匯入';

  @override
  String get importBundleMerge => '合併';

  @override
  String importBundleSuccess(int count) {
    return '成功匯入 $count 部番劇';
  }

  @override
  String get importBundleNoConflicts => '未發現衝突，正在匯入全部…';

  @override
  String get settingsDuplicateCheck => '檢查重複';

  @override
  String get settingsDuplicateCheckDesc => '尋找並合併重複的番劇記錄';

  @override
  String get duplicateCheckTitle => '重複檢查';

  @override
  String get duplicateCheckEmpty => '未發現重複';

  @override
  String duplicateCheckFound(int count) {
    return '發現 $count 組重複';
  }

  @override
  String get duplicateReasonSameId => '相同 ID';

  @override
  String get duplicateReasonSameUrl => '相同連結';

  @override
  String get duplicateReasonSameTitleSeason => '相同標題/季度';

  @override
  String duplicateGroupLabel(int index, int total, String reason) {
    return '第 $index/$total 組: $reason';
  }

  @override
  String get duplicateKeepFirst => '保留此項';

  @override
  String get duplicateMergeAll => '全部合併到此';

  @override
  String get duplicateDeleteOthers => '刪除其他項';

  @override
  String get duplicateResolved => '重複已成功解決';

  @override
  String get duplicateResolveConfirm => '解決此重複組？';

  @override
  String get addAnimeCreate => '新建番劇';

  @override
  String get addAnimeImport => '從檔案匯入';

  @override
  String get exportAsZip => '匯出為 ZIP';

  @override
  String get exportAsZipDesc => '完整資料壓縮包（番劇資料 + 封面圖片），用於備份或遷移';

  @override
  String get exportAsMarkdown => '匯出為 Markdown';

  @override
  String get exportAsMarkdownDesc => '按開播時間排列的番劇列表及觀看狀態，用於 LLM 個人化學習';

  @override
  String get trayShow => '顯示';

  @override
  String get trayQuit => '退出';

  @override
  String get settingsMinimizeToTray => '最小化到系統匣';

  @override
  String get settingsCloseToTray => '關閉到系統匣';

  @override
  String get settingsAutoStart => '開機自啟';

  @override
  String get settingsApiServer => 'API 伺服器設定';

  @override
  String get settingsApiEnabled => '本機 API 伺服器';

  @override
  String get settingsApiListenAddress => '監聽位址';

  @override
  String get settingsApiPort => '連接埠';

  @override
  String get settingsApiUsername => '使用者名稱';

  @override
  String get settingsApiPassword => '密碼';

  @override
  String settingsApiRunning(int port) {
    return '運行中，連接埠 $port';
  }

  @override
  String get settingsApiStopped => '已停止';

  @override
  String get settingsApiNeedCredentials => '監聽非 localhost 時需設定使用者名稱和密碼';

  @override
  String get settingsApiRestart => '重啟伺服器';

  @override
  String settingsApiRestarted(int port) {
    return 'API 伺服器已在連接埠 $port 重啟';
  }

  @override
  String get kanaTitle => '五十音速查';

  @override
  String get kanaScriptHiragana => '平假名';

  @override
  String get kanaScriptKatakana => '片假名';

  @override
  String get kanaSearchHint => '搜尋假名或羅馬音…';

  @override
  String kanaSearchResults(int count) {
    return '符合 ($count)';
  }

  @override
  String get kanaNoMatches => '沒有符合的假名';

  @override
  String get kanaBasicSection => '清音五十音';

  @override
  String get kanaVoicedSection => '濁音 / 半濁音';

  @override
  String get kanaYoonSection => '拗音';

  @override
  String get kanaRulesSection => '發音規則';

  @override
  String get kanaRuleMoraTitle => '一個假名一拍';

  @override
  String get kanaRuleMoraBody => '每個假名佔一個 mora。像 ka-ki-ku-ke-ko 一樣保持均勻節奏。';

  @override
  String get kanaRuleVowelsTitle => '母音穩定';

  @override
  String get kanaRuleVowelsBody => 'a, i, u, e, o 要短而清楚，不像英語弱讀母音那樣被吞掉。';

  @override
  String get kanaRuleDakutenTitle => '濁音與半濁音';

  @override
  String get kanaRuleDakutenBody => '゛讓子音濁化: k 變 g，s 變 z，t 變 d，h 變 b。゜讓 h 變 p。';

  @override
  String get kanaRuleYoonTitle => '拗音組合';

  @override
  String get kanaRuleYoonBody => '小寫 ゃ/ゅ/ょ 與 i 段假名合併: き + ゃ = きゃ kya。';

  @override
  String get kanaRuleSokuonTitle => '促音';

  @override
  String get kanaRuleSokuonBody => '小寫 っ/ッ 表示下一個子音前有短暫停頓，並雙寫子音，如 まって matte。';

  @override
  String get kanaRuleLongVowelsTitle => '長音';

  @override
  String get kanaRuleLongVowelsBody => 'ー 延長片假名音。平假名裡 おう 常讀長 o，えい 常讀長 e。';

  @override
  String get kanaRuleNTitle => 'ん / ン';

  @override
  String get kanaRuleNBody => '通常讀 n；在 m, b, p 前接近 m，在 k, g 前會變成較輕的鼻音。';

  @override
  String get statsShareStatusTitle => '包含的狀態';

  @override
  String get statsShareStatusHint => '選擇要包含的觀看狀態';

  @override
  String get statsShareLimitTitle => '大量圖片分享';

  @override
  String statsShareLimitWarning(int count) {
    return '共 $count 部，產生可能耗時較長。';
  }

  @override
  String get statsShareLimitEnable => '設定條目上限';

  @override
  String get statsShareLimitCount => '上限';

  @override
  String get statsShareLimitPriority => '優先順序';

  @override
  String get statsSharePriorityRecent => '時間近（首播日）';

  @override
  String get statsSharePriorityOldest => '時間遠（首播日）';

  @override
  String get statsShareGenerating => '正在產生圖片，可能耗時較長…';

  @override
  String statsShareGeneratingProgress(int done, int total) {
    return '載入封面: $done/$total';
  }

  @override
  String statsShareTruncated(int shown, int total) {
    return '$shown/$total 部（已截斷）';
  }

  @override
  String get settingsDesktop => '桌面';

  @override
  String get undo => '復原';

  @override
  String get backupModuleRecommendations => '推薦';

  @override
  String get recommendationsRefresh => '換一批';

  @override
  String recommendationsRefreshed(int count) {
    return '已將 $count 項移入垃圾桶';
  }

  @override
  String get recommendationsTrash => '垃圾桶';

  @override
  String get recommendationsTrashEmpty => '垃圾桶是空的。標記為不感興趣，或重新整理時略過的推薦會放在這裡。';

  @override
  String get recommendationsRestore => '還原';

  @override
  String get recommendationsRestoreAll => '全部還原';

  @override
  String recommendationsTrashedOn(String date) {
    return '$date 移入';
  }

  @override
  String get recommendationsTrashSequels => '番劇庫裡還沒有的續作';

  @override
  String get recommendationsPin => '釘選';

  @override
  String get recommendationsUnpin => '取消釘選';

  @override
  String get relatedTitle => '相關推薦';

  @override
  String get relatedEmpty => '番劇庫裡暫時沒有相關的作品。';

  @override
  String get relatedRefresh => '換一批';

  @override
  String relatedTrashTitle(String title) {
    return '垃圾桶 · $title';
  }

  @override
  String reasonSharedCategories(String categories) {
    return '同為$categories';
  }

  @override
  String reasonSharedStudio(String studio) {
    return '同為 $studio 製作';
  }

  @override
  String get reasonRelatedByDatabase => '資料庫中的關聯作品';

  @override
  String get reasonSharedTitle => '標題相近';

  @override
  String get manageViewQuarter => '按季度檢視';

  @override
  String get manageViewSeries => '按系列檢視';

  @override
  String get manageSeriesSort => '系列排序';

  @override
  String get manageSeriesSortLatest => '最新首播在前';

  @override
  String get manageSeriesSortTitle => '標題';

  @override
  String get manageSeriesSortModified => '最近編輯';

  @override
  String manageSeriesMembers(int count, int completed) {
    return '$count 部 · 已看完 $completed 部';
  }

  @override
  String get episodeMappingHelp => '請確認目前季度及其真實起始集數。缺集應保留空缺。';

  @override
  String get episodeSourceChanged => '觀看來源已變更，請重新開啟此頁面。';

  @override
  String episodeMappedLabel(Object local, Object site) {
    return '本地第 $local 集／站點第 $site 集';
  }

  @override
  String get episodeUncertain => '需要確認本季範圍或起始集數';

  @override
  String get episodeChoose => '選擇分集頁面';

  @override
  String get episodeBrowser => '在瀏覽器中開啟';

  @override
  String get episodeLeaveUnmapped => '不對應此集';

  @override
  String get episodeWebPlayer => '網頁播放器';

  @override
  String get episodeSpecials => '特別篇與其他頁面';

  @override
  String get episodeFirst => '本季在站點的起始集數';

  @override
  String get episodePlaybackFailed => '暫時無法播放，請嘗試網頁播放器或在瀏覽器中開啟本集。';

  @override
  String get episodeIncomplete => '目錄不完整，請重新整理。目前找到的最小集數不一定是本季首集。';

  @override
  String get episodeAuto => '自動識別';

  @override
  String get episodeMissing => '找不到對應分集';

  @override
  String get episodeMappingTitle => '集數對應';

  @override
  String get episodeDirectoryFailed => '分集目錄更新失敗，仍可使用已儲存的連結。';

  @override
  String get episodeGroup => '季／標題範圍';

  @override
  String get episodeInvalidRange => '請輸入正整數起始集數，末集不得小於起始集數。';

  @override
  String get episodeCollection => '開啟合集';

  @override
  String get episodeReset => '恢復自動對應';

  @override
  String get episodeLast => '本季在站點的末集（選填）';

  @override
  String get episodeNoOverride => '使用自動對應';

  @override
  String get episodeRefresh => '重新整理分集目錄';

  @override
  String episodeResume(String time) {
    return '續播 $time';
  }

  @override
  String episodeResumedFrom(String time) {
    return '已從 $time 繼續播放';
  }

  @override
  String get episodeStartOver => '從頭播放';

  @override
  String get episodePlay => '播放';

  @override
  String get episodePause => '暫停';

  @override
  String get episodeSeekBack => '倒退 5 秒';

  @override
  String get episodeSeekForward => '快轉 5 秒';

  @override
  String get episodeSpeed => '播放速度';

  @override
  String get episodeFullscreen => '全螢幕';

  @override
  String get episodeExitFullscreen => '結束全螢幕';

  @override
  String get backupModulePlayback => '播放進度';

  @override
  String get backupModuleProfile => '個人資料';

  @override
  String get backupModuleMediaSources => '媒體來源';

  @override
  String get profileTitle => '個人資料';

  @override
  String get profileName => '名稱';

  @override
  String get profileNamePlaceholder => '設定你的名稱';

  @override
  String get profileEditHint => '名稱和頭像會在你的裝置間同步';

  @override
  String get profileChangeAvatar => '選擇頭像';

  @override
  String get profileRemoveAvatar => '移除';

  @override
  String get profileAvatarError => '無法使用此圖片';

  @override
  String get profileOpenSettings => '個人資料與設定';

  @override
  String get profileAdjustAvatar => '調整頭像';

  @override
  String get profileAvatarRotate => '旋轉';

  @override
  String get profileAvatarReset => '重設';

  @override
  String get profileAvatarEditorHint => '拖曳以移動，雙指縮放或捲動滑鼠滾輪以縮放。';

  @override
  String get aiGpuTitle => '本機模型使用 GPU';

  @override
  String get aiGpuDescription => '在支援的裝置上更快。如果 GPU 無法載入或執行模型，會自動改用 CPU，並記住這一點。';

  @override
  String get aiGpuUnavailable => '此裝置沒有經過驗證的 GPU 支援，本機模型在 CPU 上執行。';

  @override
  String get aiDiagnosticsCopy => '複製';

  @override
  String get aiDiagnosticsCopied => '已複製技術詳情';

  @override
  String get aiDiagnosticsNotIncluded => '此版本未包含';

  @override
  String get aiCustomModelAdd => '新增自訂模型';

  @override
  String get aiCustomModelRepository => 'Hugging Face 儲存庫';

  @override
  String get aiCustomModelRepositoryHint => 'owner/name 或 huggingface.co 連結';

  @override
  String get aiCustomModelList => '列出檔案';

  @override
  String get aiCustomModelNoFiles => '這個儲存庫沒有 GGUF 檔案。';

  @override
  String get aiCustomModelSplit => '分成多個檔案——不支援';

  @override
  String aiCustomModelListFailed(String reason) {
    return '無法列出這個儲存庫（$reason）';
  }

  @override
  String get aiCustomModelWarningTitle => '未經驗證的模型';

  @override
  String get aiCustomModelWarningBody =>
      '這個模型沒有在本應用程式中測試過。它可能無法載入、執行緩慢或記憶體不足，回答也可能品質差或出錯。';

  @override
  String aiCustomModelArchSupported(String architecture) {
    return '架構：$architecture——內建 llama.cpp 支援';
  }

  @override
  String aiCustomModelArchUnsupported(String architecture) {
    return '架構：$architecture——內建 llama.cpp 不支援，很可能無法載入';
  }

  @override
  String get aiCustomModelArchUnknown => '架構：未知——無法讀取檔案標頭';

  @override
  String aiCustomModelStorage(String size) {
    return '需要約 $size 儲存空間，執行時也需要差不多同樣多的可用記憶體';
  }

  @override
  String aiCustomModelLicense(String license) {
    return '授權：$license。遵守授權由你自行負責。';
  }

  @override
  String get aiCustomModelLicenseUnknown => '授權：未註明。請自行確認。';

  @override
  String get aiCustomModelAccept => '我了解這個模型不受支援';

  @override
  String get aiCustomModelBadge => '未驗證';

  @override
  String get aiCustomModelRemove => '從清單中移除';

  @override
  String get aiModelRename => '重新命名';

  @override
  String get aiModelAliasHint => '留空則使用自動產生的名稱';

  @override
  String get aiModelSave => '儲存';

  @override
  String get aiOnlineAddTitle => '新增線上來源';

  @override
  String get aiOnlineSearch => '搜尋';

  @override
  String get aiOnlineEndpointChoice => '服務端點';

  @override
  String get aiOnlineCustomEndpoint => '其他位址';

  @override
  String get aiOnlineDocs => '文件';

  @override
  String get aiOnlineModels => '模型';

  @override
  String get aiOnlineNoModels => '還沒有模型。取得該來源的模型清單，或手動新增模型 ID。';

  @override
  String get aiOnlineFetchModels => '取得模型';

  @override
  String aiOnlineFetchFailed(String detail) {
    return '無法取得該來源的模型清單（$detail）';
  }

  @override
  String get aiOnlineFromCatalog => '改為顯示內建目錄中的模型，該來源不一定全部提供。';

  @override
  String get aiOnlineAddModelId => '新增模型 ID';

  @override
  String get aiOnlineModelIdHint => '例如 gpt-4o-mini';

  @override
  String get aiOnlineAlias => '名稱';

  @override
  String get aiOnlineAliasHint => '留空則使用自動產生的名稱';

  @override
  String aiOnlineOriginalId(String id) {
    return '模型 ID：$id';
  }

  @override
  String get aiOnlineShowAll => '同時顯示非對話模型';

  @override
  String aiOnlineContext(String size) {
    return '上下文 $size';
  }

  @override
  String get aiOnlineSelectModels => '選擇模型';

  @override
  String get aiOnlineDone => '完成';

  @override
  String get aiOnlineRemoveModel => '移除模型';

  @override
  String get aiOnlineLocalServer => '執行在你自己的裝置上';

  @override
  String get widgetToWatch => '集待看';

  @override
  String get widgetToday => '今日';

  @override
  String get widgetCaughtUp => '已全部看完';

  @override
  String get widgetNoUpdatesToday => '今日無更新';

  @override
  String get widgetNext => '接下來';

  @override
  String widgetEpisode(String number) {
    return '第$number集';
  }

  @override
  String widgetSeriesCount(String count) {
    return '$count 部';
  }

  @override
  String get settingsWidgets => '桌面小工具';

  @override
  String get settingsWidgetTextSize => '小工具字級';

  @override
  String get settingsWidgetTextSizeDesc => '下方為預覽；桌面上的小工具會在幾秒內更新。';

  @override
  String get settingsWidgetsDesc => '分別設定各小工具的字級，並附預覽';

  @override
  String get settingsWidgetLarge => '大型小工具';

  @override
  String get settingsWidgetStrip => '橫條小工具';

  @override
  String get aiSettingsEntryDesc => 'AI 來源、模型與技術細節';

  @override
  String get episodeOpenExternal => '使用外部播放器開啟';

  @override
  String get manageDownloadsTooltip => '下載任務';

  @override
  String get manageMediaLibraryTooltip => '媒體庫與整理';

  @override
  String get manageViewAndFilters => '檢視與篩選';

  @override
  String get manageFilters => '篩選';

  @override
  String get manageFiltersAndSort => '篩選與排序';

  @override
  String get manageViewMode => '顯示方式';

  @override
  String get manageViewQuarterShort => '季度';

  @override
  String get manageViewSeriesShort => '系列';

  @override
  String get manageClearFilters => '清除篩選';

  @override
  String get manageClearSearch => '清除搜尋';

  @override
  String get manageDone => '完成';
}
