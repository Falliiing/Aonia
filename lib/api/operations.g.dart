part of 'netease.dart';

class NeteaseOperations {
  const NeteaseOperations._(this._music);
  final NeteaseMusic _music;
  Future<Json> activateInitProfile([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.activateInitProfile, parameters);
  Future<Json> adGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.adGet, parameters);
  Future<Json> adListeningRights([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.adListeningRights, parameters);
  Future<Json> adListeningRightsGain([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.adListeningRightsGain, parameters);
  Future<Json> aidjContentRcmd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.aidjContentRcmd, parameters);
  Future<Json> album([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.album, parameters);
  Future<Json> albumDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumDetail, parameters);
  Future<Json> albumDetailDynamic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumDetailDynamic, parameters);
  Future<Json> albumList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumList, parameters);
  Future<Json> albumListStyle([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumListStyle, parameters);
  Future<Json> albumNew([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumNew, parameters);
  Future<Json> albumNewest([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumNewest, parameters);
  Future<Json> albumPrivilege([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumPrivilege, parameters);
  Future<Json> albumSongsaleboard([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumSongsaleboard, parameters);
  Future<Json> albumSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumSub, parameters);
  Future<Json> albumSublist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.albumSublist, parameters);
  Future<Json> api([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.api, parameters);
  Future<Json> artistAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistAlbum, parameters);
  Future<Json> artistDesc([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistDesc, parameters);
  Future<Json> artistDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistDetail, parameters);
  Future<Json> artistDetailDynamic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistDetailDynamic, parameters);
  Future<Json> artistFans([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistFans, parameters);
  Future<Json> artistFollowCount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistFollowCount, parameters);
  Future<Json> artistList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistList, parameters);
  Future<Json> artistMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistMv, parameters);
  Future<Json> artistNewMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistNewMv, parameters);
  Future<Json> artistNewSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistNewSong, parameters);
  Future<Json> artistNewSongMvListV2([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistNewSongMvListV2, parameters);
  Future<Json> artistNewSongPlayall([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistNewSongPlayall, parameters);
  Future<Json> artistSongs([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistSongs, parameters);
  Future<Json> artistSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistSub, parameters);
  Future<Json> artistSublist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistSublist, parameters);
  Future<Json> artistTopSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistTopSong, parameters);
  Future<Json> artistVideo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artistVideo, parameters);
  Future<Json> artists([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.artists, parameters);
  Future<Json> audioMatch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.audioMatch, parameters);
  Future<Json> avatarUpload([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.avatarUpload, parameters);
  Future<Json> banner([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.banner, parameters);
  Future<Json> bannerV3([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.bannerV3, parameters);
  Future<Json> batch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.batch, parameters);
  Future<Json> broadcastCategoryRegionGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.broadcastCategoryRegionGet, parameters);
  Future<Json> broadcastChannelCollectList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.broadcastChannelCollectList, parameters);
  Future<Json> broadcastChannelCurrentinfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.broadcastChannelCurrentinfo, parameters);
  Future<Json> broadcastChannelList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.broadcastChannelList, parameters);
  Future<Json> broadcastSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.broadcastSub, parameters);
  Future<Json> calendar([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.calendar, parameters);
  Future<Json> captchaSafeSent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.captchaSafeSent, parameters);
  Future<Json> captchaSent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.captchaSent, parameters);
  Future<Json> captchaSentV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.captchaSentV1, parameters);
  Future<Json> captchaVerify([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.captchaVerify, parameters);
  Future<Json> cellphoneExistenceCheck([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cellphoneExistenceCheck, parameters);
  Future<Json> chartDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.chartDetail, parameters);
  Future<Json> chartSongDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.chartSongDetail, parameters);
  Future<Json> checkMusic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.checkMusic, parameters);
  Future<Json> cloud([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloud, parameters);
  Future<Json> cloudImport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudImport, parameters);
  Future<Json> cloudLyricGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudLyricGet, parameters);
  Future<Json> cloudMatch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudMatch, parameters);
  Future<Json> cloudUploadComplete([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudUploadComplete, parameters);
  Future<Json> cloudUploadToken([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudUploadToken, parameters);
  Future<Json> cloudsearch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.cloudsearch, parameters);
  Future<Json> comment([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.comment, parameters);
  Future<Json> commentAdd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentAdd, parameters);
  Future<Json> commentAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentAlbum, parameters);
  Future<Json> commentDefaultText([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentDefaultText, parameters);
  Future<Json> commentDelete([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentDelete, parameters);
  Future<Json> commentDj([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentDj, parameters);
  Future<Json> commentEvent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentEvent, parameters);
  Future<Json> commentFloor([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentFloor, parameters);
  Future<Json> commentHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentHot, parameters);
  Future<Json> commentHotwallSquareInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentHotwallSquareInfo, parameters);
  Future<Json> commentHugList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentHugList, parameters);
  Future<Json> commentInfoList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentInfoList, parameters);
  Future<Json> commentLike([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentLike, parameters);
  Future<Json> commentMusic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentMusic, parameters);
  Future<Json> commentMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentMv, parameters);
  Future<Json> commentNew([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentNew, parameters);
  Future<Json> commentPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentPlaylist, parameters);
  Future<Json> commentReply([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentReply, parameters);
  Future<Json> commentReport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentReport, parameters);
  Future<Json> commentVideo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.commentVideo, parameters);
  Future<Json> countriesCodeList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.countriesCodeList, parameters);
  Future<Json> creatorAuthinfoGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.creatorAuthinfoGet, parameters);
  Future<Json> dailySignin([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.dailySignin, parameters);
  Future<Json> decrypt([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.decrypt, parameters);
  Future<Json> deviceKickoff([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.deviceKickoff, parameters);
  Future<Json> deviceList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.deviceList, parameters);
  Future<Json> deviceinfoCenterUpload([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.deviceinfoCenterUpload, parameters);
  Future<Json> digitalAlbumDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.digitalAlbumDetail, parameters);
  Future<Json> digitalAlbumOrdering([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.digitalAlbumOrdering, parameters);
  Future<Json> digitalAlbumPurchased([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.digitalAlbumPurchased, parameters);
  Future<Json> digitalAlbumSales([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.digitalAlbumSales, parameters);
  Future<Json> dislikeList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.dislikeList, parameters);
  Future<Json> djRadioTop([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djRadioTop, parameters);
  Future<Json> djBanner([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djBanner, parameters);
  Future<Json> djCategoryExcludehot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djCategoryExcludehot, parameters);
  Future<Json> djCategoryList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djCategoryList, parameters);
  Future<Json> djCategoryRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djCategoryRecommend, parameters);
  Future<Json> djCatelist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djCatelist, parameters);
  Future<Json> djDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDetail, parameters);
  Future<Json> djDifmAllStyleChannel([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDifmAllStyleChannel, parameters);
  Future<Json> djDifmChannelSubscribe([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDifmChannelSubscribe, parameters);
  Future<Json> djDifmChannelUnsubscribe([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDifmChannelUnsubscribe, parameters);
  Future<Json> djDifmPlayingTracksList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDifmPlayingTracksList, parameters);
  Future<Json> djDifmSubscribeChannelsGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djDifmSubscribeChannelsGet, parameters);
  Future<Json> djHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djHot, parameters);
  Future<Json> djPaygift([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djPaygift, parameters);
  Future<Json> djPersonalizeRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djPersonalizeRecommend, parameters);
  Future<Json> djProgram([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djProgram, parameters);
  Future<Json> djProgramDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djProgramDetail, parameters);
  Future<Json> djProgramToplist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djProgramToplist, parameters);
  Future<Json> djProgramToplistHours([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djProgramToplistHours, parameters);
  Future<Json> djRadioHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djRadioHot, parameters);
  Future<Json> djRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djRecommend, parameters);
  Future<Json> djRecommendType([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djRecommendType, parameters);
  Future<Json> djSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djSub, parameters);
  Future<Json> djSublist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djSublist, parameters);
  Future<Json> djSubscriber([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djSubscriber, parameters);
  Future<Json> djTodayPerfered([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djTodayPerfered, parameters);
  Future<Json> djToplist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djToplist, parameters);
  Future<Json> djToplistHours([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djToplistHours, parameters);
  Future<Json> djToplistNewcomer([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djToplistNewcomer, parameters);
  Future<Json> djToplistPay([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djToplistPay, parameters);
  Future<Json> djToplistPopular([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.djToplistPopular, parameters);
  Future<Json> eapiDecrypt([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.eapiDecrypt, parameters);
  Future<Json> event([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.event, parameters);
  Future<Json> eventDel([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.eventDel, parameters);
  Future<Json> eventForward([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.eventForward, parameters);
  Future<Json> eventPrivacy([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.eventPrivacy, parameters);
  Future<Json> eventSearch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.eventSearch, parameters);
  Future<Json> fansGroupDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fansGroupDetail, parameters);
  Future<Json> fansGroupFeedRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fansGroupFeedRecommend, parameters);
  Future<Json> fansGroupUserGroupDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fansGroupUserGroupDetail, parameters);
  Future<Json> fansGroupUserGroups([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fansGroupUserGroups, parameters);
  Future<Json> fanscenterBasicinfoAgeGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fanscenterBasicinfoAgeGet, parameters);
  Future<Json> fanscenterBasicinfoGenderGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fanscenterBasicinfoGenderGet, parameters);
  Future<Json> fanscenterBasicinfoProvinceGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fanscenterBasicinfoProvinceGet, parameters);
  Future<Json> fanscenterOverviewGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fanscenterOverviewGet, parameters);
  Future<Json> fanscenterTrendList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fanscenterTrendList, parameters);
  Future<Json> fmTrash([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.fmTrash, parameters);
  Future<Json> follow([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.follow, parameters);
  Future<Json> getUserids([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.getUserids, parameters);
  Future<Json> historyRecommendSongs([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.historyRecommendSongs, parameters);
  Future<Json> historyRecommendSongsDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.historyRecommendSongsDetail, parameters);
  Future<Json> homepageBlockPage([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.homepageBlockPage, parameters);
  Future<Json> homepageDragonBall([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.homepageDragonBall, parameters);
  Future<Json> hotTopic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.hotTopic, parameters);
  Future<Json> hugComment([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.hugComment, parameters);
  Future<Json> innerVersion([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.innerVersion, parameters);
  Future<Json> lbsCityCode([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.lbsCityCode, parameters);
  Future<Json> like([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.like, parameters);
  Future<Json> likeV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.likeV1, parameters);
  Future<Json> likelist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.likelist, parameters);
  Future<Json> listenDataRealtimeReport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataRealtimeReport, parameters);
  Future<Json> listenDataReport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataReport, parameters);
  Future<Json> listenDataSongPlayRank([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataSongPlayRank, parameters);
  Future<Json> listenDataTodaySong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataTodaySong, parameters);
  Future<Json> listenDataTotal([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataTotal, parameters);
  Future<Json> listenDataYearReport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listenDataYearReport, parameters);
  Future<Json> listentogetherAccept([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherAccept, parameters);
  Future<Json> listentogetherEnd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherEnd, parameters);
  Future<Json> listentogetherHeatbeat([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherHeatbeat, parameters);
  Future<Json> listentogetherPlayCommand([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherPlayCommand, parameters);
  Future<Json> listentogetherRoomCheck([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherRoomCheck, parameters);
  Future<Json> listentogetherRoomCreate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherRoomCreate, parameters);
  Future<Json> listentogetherStatus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherStatus, parameters);
  Future<Json> listentogetherSyncListCommand([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherSyncListCommand, parameters);
  Future<Json> listentogetherSyncPlaylistGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.listentogetherSyncPlaylistGet, parameters);
  Future<Json> login([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.login, parameters);
  Future<Json> loginCellphone([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginCellphone, parameters);
  Future<Json> loginQrCheck([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginQrCheck, parameters);
  Future<Json> loginQrCreate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginQrCreate, parameters);
  Future<Json> loginQrKey([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginQrKey, parameters);
  Future<Json> loginRefresh([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginRefresh, parameters);
  Future<Json> loginStatus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.loginStatus, parameters);
  Future<Json> logout([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.logout, parameters);
  Future<Json> lyric([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.lyric, parameters);
  Future<Json> lyricNew([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.lyricNew, parameters);
  Future<Json> middlePlayDoLottery([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.middlePlayDoLottery, parameters);
  Future<Json> middlePlayLotteryRemainChance([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.middlePlayLotteryRemainChance, parameters);
  Future<Json> mlogMusicRcmd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mlogMusicRcmd, parameters);
  Future<Json> mlogMycollect([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mlogMycollect, parameters);
  Future<Json> mlogToVideo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mlogToVideo, parameters);
  Future<Json> mlogUrl([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mlogUrl, parameters);
  Future<Json> msgComments([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgComments, parameters);
  Future<Json> msgForwards([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgForwards, parameters);
  Future<Json> msgNotices([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgNotices, parameters);
  Future<Json> msgPrivate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgPrivate, parameters);
  Future<Json> msgPrivateHistory([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgPrivateHistory, parameters);
  Future<Json> msgRecentcontact([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.msgRecentcontact, parameters);
  Future<Json> musicFirstListenInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicFirstListenInfo, parameters);
  Future<Json> musicianCloudbean([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianCloudbean, parameters);
  Future<Json> musicianCloudbeanObtain([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianCloudbeanObtain, parameters);
  Future<Json> musicianDataOverview([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianDataOverview, parameters);
  Future<Json> musicianPlayTrend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianPlayTrend, parameters);
  Future<Json> musicianSign([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianSign, parameters);
  Future<Json> musicianTasks([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianTasks, parameters);
  Future<Json> musicianTasksNew([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianTasksNew, parameters);
  Future<Json> musicianVipTasks([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.musicianVipTasks, parameters);
  Future<Json> mvAll([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvAll, parameters);
  Future<Json> mvDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvDetail, parameters);
  Future<Json> mvDetailInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvDetailInfo, parameters);
  Future<Json> mvExclusiveRcmd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvExclusiveRcmd, parameters);
  Future<Json> mvFirst([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvFirst, parameters);
  Future<Json> mvSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvSub, parameters);
  Future<Json> mvSublist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvSublist, parameters);
  Future<Json> mvUrl([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.mvUrl, parameters);
  Future<Json> nicknameCheck([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.nicknameCheck, parameters);
  Future<Json> personalFm([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalFm, parameters);
  Future<Json> personalFmMode([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalFmMode, parameters);
  Future<Json> personalized([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalized, parameters);
  Future<Json> personalizedDjprogram([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalizedDjprogram, parameters);
  Future<Json> personalizedMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalizedMv, parameters);
  Future<Json> personalizedNewsong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalizedNewsong, parameters);
  Future<Json> personalizedPrivatecontent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalizedPrivatecontent, parameters);
  Future<Json> personalizedPrivatecontentList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.personalizedPrivatecontentList, parameters);
  Future<Json> plCount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.plCount, parameters);
  Future<Json> playlistCategoryList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistCategoryList, parameters);
  Future<Json> playlistCatlist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistCatlist, parameters);
  Future<Json> playlistCoverUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistCoverUpdate, parameters);
  Future<Json> playlistCreate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistCreate, parameters);
  Future<Json> playlistDelete([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistDelete, parameters);
  Future<Json> playlistDescUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistDescUpdate, parameters);
  Future<Json> playlistDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistDetail, parameters);
  Future<Json> playlistDetailDynamic([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistDetailDynamic, parameters);
  Future<Json> playlistDetailRcmdGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistDetailRcmdGet, parameters);
  Future<Json> playlistHighqualityTags([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistHighqualityTags, parameters);
  Future<Json> playlistHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistHot, parameters);
  Future<Json> playlistImportNameTaskCreate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistImportNameTaskCreate, parameters);
  Future<Json> playlistImportTaskStatus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistImportTaskStatus, parameters);
  Future<Json> playlistMylike([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistMylike, parameters);
  Future<Json> playlistNameUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistNameUpdate, parameters);
  Future<Json> playlistOrderUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistOrderUpdate, parameters);
  Future<Json> playlistPrivacy([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistPrivacy, parameters);
  Future<Json> playlistSubscribe([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistSubscribe, parameters);
  Future<Json> playlistSubscribers([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistSubscribers, parameters);
  Future<Json> playlistTagsUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistTagsUpdate, parameters);
  Future<Json> playlistTrackAdd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistTrackAdd, parameters);
  Future<Json> playlistTrackAll([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistTrackAll, parameters);
  Future<Json> playlistTrackDelete([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistTrackDelete, parameters);
  Future<Json> playlistTracks([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistTracks, parameters);
  Future<Json> playlistUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistUpdate, parameters);
  Future<Json> playlistUpdatePlaycount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistUpdatePlaycount, parameters);
  Future<Json> playlistVideoRecent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playlistVideoRecent, parameters);
  Future<Json> playmodeIntelligenceList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playmodeIntelligenceList, parameters);
  Future<Json> playmodeSongVector([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.playmodeSongVector, parameters);
  Future<Json> programRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.programRecommend, parameters);
  Future<Json> radioSportGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.radioSportGet, parameters);
  Future<Json> rebind([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.rebind, parameters);
  Future<Json> recentListenList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recentListenList, parameters);
  Future<Json> recommendCategoryConfigs([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendCategoryConfigs, parameters);
  Future<Json> recommendCategorySet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendCategorySet, parameters);
  Future<Json> recommendCategorySongs([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendCategorySongs, parameters);
  Future<Json> recommendResource([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendResource, parameters);
  Future<Json> recommendSongs([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendSongs, parameters);
  Future<Json> recommendSongsDislike([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendSongsDislike, parameters);
  Future<Json> recommendSongsV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recommendSongsV1, parameters);
  Future<Json> recordRecentAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentAlbum, parameters);
  Future<Json> recordRecentDj([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentDj, parameters);
  Future<Json> recordRecentPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentPlaylist, parameters);
  Future<Json> recordRecentSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentSong, parameters);
  Future<Json> recordRecentVideo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentVideo, parameters);
  Future<Json> recordRecentVoice([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.recordRecentVoice, parameters);
  Future<Json> registerAnonimous([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerAnonimous, parameters);
  Future<Json> registerCellphone([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerCellphone, parameters);
  Future<Json> registerChecktokenV2([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerChecktokenV2, parameters);
  Future<Json> registerChecktokenV3([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerChecktokenV3, parameters);
  Future<Json> registerNeapikey([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerNeapikey, parameters);
  Future<Json> registerXeapikey([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.registerXeapikey, parameters);
  Future<Json> relatedAllvideo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.relatedAllvideo, parameters);
  Future<Json> relatedPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.relatedPlaylist, parameters);
  Future<Json> relayPlayStateSubmit([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.relayPlayStateSubmit, parameters);
  Future<Json> repUgcActivityCollect([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcActivityCollect, parameters);
  Future<Json> repUgcActivityGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcActivityGet, parameters);
  Future<Json> repUgcExamInfoGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcExamInfoGet, parameters);
  Future<Json> repUgcExamQuestionSingleGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcExamQuestionSingleGet, parameters);
  Future<Json> repUgcExamResultGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcExamResultGet, parameters);
  Future<Json> repUgcExamStart([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcExamStart, parameters);
  Future<Json> repUgcExamSubmit([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcExamSubmit, parameters);
  Future<Json> repUgcUserCollectVip([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcUserCollectVip, parameters);
  Future<Json> repUgcUserGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcUserGet, parameters);
  Future<Json> repUgcUserSign([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcUserSign, parameters);
  Future<Json> repUgcUserVip([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.repUgcUserVip, parameters);
  Future<Json> resourceLike([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.resourceLike, parameters);
  Future<Json> satiResourceList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiResourceList, parameters);
  Future<Json> satiResourceListMore([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiResourceListMore, parameters);
  Future<Json> satiResourceSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiResourceSub, parameters);
  Future<Json> satiResourceSubList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiResourceSubList, parameters);
  Future<Json> satiTagList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiTagList, parameters);
  Future<Json> satiTimesceneResourcesGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.satiTimesceneResourcesGet, parameters);
  Future<Json> scrobble([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.scrobble, parameters);
  Future<Json> scrobbleV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.scrobbleV1, parameters);
  Future<Json> search([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.search, parameters);
  Future<Json> searchDefault([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchDefault, parameters);
  Future<Json> searchHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchHot, parameters);
  Future<Json> searchHotDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchHotDetail, parameters);
  Future<Json> searchLyric([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchLyric, parameters);
  Future<Json> searchMatch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchMatch, parameters);
  Future<Json> searchMultimatch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchMultimatch, parameters);
  Future<Json> searchSongListPage([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchSongListPage, parameters);
  Future<Json> searchSuggest([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchSuggest, parameters);
  Future<Json> searchSuggestMobile([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchSuggestMobile, parameters);
  Future<Json> searchSuggestPc([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.searchSuggestPc, parameters);
  Future<Json> sendAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sendAlbum, parameters);
  Future<Json> sendPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sendPlaylist, parameters);
  Future<Json> sendSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sendSong, parameters);
  Future<Json> sendText([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sendText, parameters);
  Future<Json> setting([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.setting, parameters);
  Future<Json> shareResource([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.shareResource, parameters);
  Future<Json> sheetList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sheetList, parameters);
  Future<Json> sheetPreview([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.sheetPreview, parameters);
  Future<Json> signHappyInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.signHappyInfo, parameters);
  Future<Json> signinProgress([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.signinProgress, parameters);
  Future<Json> simiArtist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.simiArtist, parameters);
  Future<Json> simiMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.simiMv, parameters);
  Future<Json> simiPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.simiPlaylist, parameters);
  Future<Json> simiSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.simiSong, parameters);
  Future<Json> simiUser([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.simiUser, parameters);
  Future<Json> songChorus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songChorus, parameters);
  Future<Json> songCloudDownload([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songCloudDownload, parameters);
  Future<Json> songCopyrightRcmd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songCopyrightRcmd, parameters);
  Future<Json> songCreators([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songCreators, parameters);
  Future<Json> songDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songDetail, parameters);
  Future<Json> songDownlist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songDownlist, parameters);
  Future<Json> songDownloadUrl([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songDownloadUrl, parameters);
  Future<Json> songDownloadUrlV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songDownloadUrlV1, parameters);
  Future<Json> songDynamicCover([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songDynamicCover, parameters);
  Future<Json> songLike([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLike, parameters);
  Future<Json> songLikeCheck([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLikeCheck, parameters);
  Future<Json> songLyricsMark([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLyricsMark, parameters);
  Future<Json> songLyricsMarkAdd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLyricsMarkAdd, parameters);
  Future<Json> songLyricsMarkDel([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLyricsMarkDel, parameters);
  Future<Json> songLyricsMarkUserPage([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songLyricsMarkUserPage, parameters);
  Future<Json> songMonthdownlist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songMonthdownlist, parameters);
  Future<Json> songMusicDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songMusicDetail, parameters);
  Future<Json> songOrderUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songOrderUpdate, parameters);
  Future<Json> songPurchased([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songPurchased, parameters);
  Future<Json> songRedCount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songRedCount, parameters);
  Future<Json> songSimiGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songSimiGet, parameters);
  Future<Json> songSingledownlist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songSingledownlist, parameters);
  Future<Json> songUrl([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songUrl, parameters);
  Future<Json> songUrlMatch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songUrlMatch, parameters);
  Future<Json> songUrlNcmget([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songUrlNcmget, parameters);
  Future<Json> songUrlV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songUrlV1, parameters);
  Future<Json> songUrlV1302([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songUrlV1302, parameters);
  Future<Json> songWikiInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songWikiInfo, parameters);
  Future<Json> songWikiSummary([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.songWikiSummary, parameters);
  Future<Json> starpickCommentsSummary([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.starpickCommentsSummary, parameters);
  Future<Json> styleAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.styleAlbum, parameters);
  Future<Json> styleArtist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.styleArtist, parameters);
  Future<Json> styleDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.styleDetail, parameters);
  Future<Json> styleList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.styleList, parameters);
  Future<Json> stylePlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.stylePlaylist, parameters);
  Future<Json> stylePreference([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.stylePreference, parameters);
  Future<Json> styleSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.styleSong, parameters);
  Future<Json> summaryAnnual([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.summaryAnnual, parameters);
  Future<Json> thinktankAuditResourceDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.thinktankAuditResourceDetail, parameters);
  Future<Json> thinktankAuditResourceUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.thinktankAuditResourceUpdate, parameters);
  Future<Json> thresholdDetailGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.thresholdDetailGet, parameters);
  Future<Json> topAlbum([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topAlbum, parameters);
  Future<Json> topArtists([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topArtists, parameters);
  Future<Json> topList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topList, parameters);
  Future<Json> topMv([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topMv, parameters);
  Future<Json> topPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topPlaylist, parameters);
  Future<Json> topPlaylistHighquality([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topPlaylistHighquality, parameters);
  Future<Json> topSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topSong, parameters);
  Future<Json> topicDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topicDetail, parameters);
  Future<Json> topicDetailEventHot([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topicDetailEventHot, parameters);
  Future<Json> topicSublist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.topicSublist, parameters);
  Future<Json> toplist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.toplist, parameters);
  Future<Json> toplistArtist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.toplistArtist, parameters);
  Future<Json> toplistDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.toplistDetail, parameters);
  Future<Json> toplistDetailV2([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.toplistDetailV2, parameters);
  Future<Json> ugcAlbumGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcAlbumGet, parameters);
  Future<Json> ugcArtistGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcArtistGet, parameters);
  Future<Json> ugcArtistSearch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcArtistSearch, parameters);
  Future<Json> ugcDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcDetail, parameters);
  Future<Json> ugcMvGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcMvGet, parameters);
  Future<Json> ugcSongGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcSongGet, parameters);
  Future<Json> ugcUserDevote([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.ugcUserDevote, parameters);
  Future<Json> userAccount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userAccount, parameters);
  Future<Json> userAudio([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userAudio, parameters);
  Future<Json> userBinding([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userBinding, parameters);
  Future<Json> userBindingcellphone([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userBindingcellphone, parameters);
  Future<Json> userCloud([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userCloud, parameters);
  Future<Json> userCloudDel([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userCloudDel, parameters);
  Future<Json> userCloudDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userCloudDetail, parameters);
  Future<Json> userCommentHistory([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userCommentHistory, parameters);
  Future<Json> userDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userDetail, parameters);
  Future<Json> userDetailNew([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userDetailNew, parameters);
  Future<Json> userDj([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userDj, parameters);
  Future<Json> userEvent([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userEvent, parameters);
  Future<Json> userEventAll([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userEventAll, parameters);
  Future<Json> userFollowMixed([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userFollowMixed, parameters);
  Future<Json> userFolloweds([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userFolloweds, parameters);
  Future<Json> userFollows([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userFollows, parameters);
  Future<Json> userLevel([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userLevel, parameters);
  Future<Json> userMedal([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userMedal, parameters);
  Future<Json> userMutualfollowGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userMutualfollowGet, parameters);
  Future<Json> userPlaylist([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userPlaylist, parameters);
  Future<Json> userPlaylistCollect([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userPlaylistCollect, parameters);
  Future<Json> userPlaylistCreate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userPlaylistCreate, parameters);
  Future<Json> userRecord([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userRecord, parameters);
  Future<Json> userReplacephone([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userReplacephone, parameters);
  Future<Json> userSocialStatus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userSocialStatus, parameters);
  Future<Json> userSocialStatusEdit([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userSocialStatusEdit, parameters);
  Future<Json> userSocialStatusRcmd([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userSocialStatusRcmd, parameters);
  Future<Json> userSocialStatusSupport([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userSocialStatusSupport, parameters);
  Future<Json> userSubcount([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userSubcount, parameters);
  Future<Json> userUpdate([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.userUpdate, parameters);
  Future<Json> verifyGetQr([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.verifyGetQr, parameters);
  Future<Json> verifyQrcodestatus([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.verifyQrcodestatus, parameters);
  Future<Json> videoCategoryList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoCategoryList, parameters);
  Future<Json> videoDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoDetail, parameters);
  Future<Json> videoDetailInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoDetailInfo, parameters);
  Future<Json> videoGroup([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoGroup, parameters);
  Future<Json> videoGroupList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoGroupList, parameters);
  Future<Json> videoSub([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoSub, parameters);
  Future<Json> videoTimelineAll([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoTimelineAll, parameters);
  Future<Json> videoTimelineRecommend([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoTimelineRecommend, parameters);
  Future<Json> videoUrl([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.videoUrl, parameters);
  Future<Json> vipGrowthpoint([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipGrowthpoint, parameters);
  Future<Json> vipGrowthpointDetails([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipGrowthpointDetails, parameters);
  Future<Json> vipGrowthpointGet([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipGrowthpointGet, parameters);
  Future<Json> vipGrowthpointGetall([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipGrowthpointGetall, parameters);
  Future<Json> vipInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipInfo, parameters);
  Future<Json> vipInfoV2([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipInfoV2, parameters);
  Future<Json> vipSign([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipSign, parameters);
  Future<Json> vipSignDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipSignDetail, parameters);
  Future<Json> vipSignHistory([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipSignHistory, parameters);
  Future<Json> vipSignInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipSignInfo, parameters);
  Future<Json> vipTasks([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipTasks, parameters);
  Future<Json> vipTasksV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipTasksV1, parameters);
  Future<Json> vipTimemachine([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.vipTimemachine, parameters);
  Future<Json> voiceDelete([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voiceDelete, parameters);
  Future<Json> voiceDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voiceDetail, parameters);
  Future<Json> voiceLyric([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voiceLyric, parameters);
  Future<Json> voiceUpload([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voiceUpload, parameters);
  Future<Json> voicelistDetail([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistDetail, parameters);
  Future<Json> voicelistList([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistList, parameters);
  Future<Json> voicelistListSearch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistListSearch, parameters);
  Future<Json> voicelistMyCreated([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistMyCreated, parameters);
  Future<Json> voicelistSearch([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistSearch, parameters);
  Future<Json> voicelistTrans([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.voicelistTrans, parameters);
  Future<Json> weblog([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.weblog, parameters);
  Future<Json> yunbei([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbei, parameters);
  Future<Json> yunbeiExpense([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiExpense, parameters);
  Future<Json> yunbeiInfo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiInfo, parameters);
  Future<Json> yunbeiRcmdSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiRcmdSong, parameters);
  Future<Json> yunbeiRcmdSongHistory([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiRcmdSongHistory, parameters);
  Future<Json> yunbeiReceipt([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiReceipt, parameters);
  Future<Json> yunbeiSign([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiSign, parameters);
  Future<Json> yunbeiTaskFinish([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTaskFinish, parameters);
  Future<Json> yunbeiTaskFinishV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTaskFinishV1, parameters);
  Future<Json> yunbeiTaskListV1([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTaskListV1, parameters);
  Future<Json> yunbeiTaskRecommendSong([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTaskRecommendSong, parameters);
  Future<Json> yunbeiTasks([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTasks, parameters);
  Future<Json> yunbeiTasksTodo([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiTasksTodo, parameters);
  Future<Json> yunbeiToday([Json parameters = const {}]) =>
      _music.call(NeteaseEndpoint.yunbeiToday, parameters);
  Future<Json> Function([Json]) operator [](
    NeteaseEndpoint endpoint,
  ) => switch (endpoint) {
    NeteaseEndpoint.activateInitProfile => activateInitProfile,
    NeteaseEndpoint.adGet => adGet,
    NeteaseEndpoint.adListeningRights => adListeningRights,
    NeteaseEndpoint.adListeningRightsGain => adListeningRightsGain,
    NeteaseEndpoint.aidjContentRcmd => aidjContentRcmd,
    NeteaseEndpoint.album => album,
    NeteaseEndpoint.albumDetail => albumDetail,
    NeteaseEndpoint.albumDetailDynamic => albumDetailDynamic,
    NeteaseEndpoint.albumList => albumList,
    NeteaseEndpoint.albumListStyle => albumListStyle,
    NeteaseEndpoint.albumNew => albumNew,
    NeteaseEndpoint.albumNewest => albumNewest,
    NeteaseEndpoint.albumPrivilege => albumPrivilege,
    NeteaseEndpoint.albumSongsaleboard => albumSongsaleboard,
    NeteaseEndpoint.albumSub => albumSub,
    NeteaseEndpoint.albumSublist => albumSublist,
    NeteaseEndpoint.api => api,
    NeteaseEndpoint.artistAlbum => artistAlbum,
    NeteaseEndpoint.artistDesc => artistDesc,
    NeteaseEndpoint.artistDetail => artistDetail,
    NeteaseEndpoint.artistDetailDynamic => artistDetailDynamic,
    NeteaseEndpoint.artistFans => artistFans,
    NeteaseEndpoint.artistFollowCount => artistFollowCount,
    NeteaseEndpoint.artistList => artistList,
    NeteaseEndpoint.artistMv => artistMv,
    NeteaseEndpoint.artistNewMv => artistNewMv,
    NeteaseEndpoint.artistNewSong => artistNewSong,
    NeteaseEndpoint.artistNewSongMvListV2 => artistNewSongMvListV2,
    NeteaseEndpoint.artistNewSongPlayall => artistNewSongPlayall,
    NeteaseEndpoint.artistSongs => artistSongs,
    NeteaseEndpoint.artistSub => artistSub,
    NeteaseEndpoint.artistSublist => artistSublist,
    NeteaseEndpoint.artistTopSong => artistTopSong,
    NeteaseEndpoint.artistVideo => artistVideo,
    NeteaseEndpoint.artists => artists,
    NeteaseEndpoint.audioMatch => audioMatch,
    NeteaseEndpoint.avatarUpload => avatarUpload,
    NeteaseEndpoint.banner => banner,
    NeteaseEndpoint.bannerV3 => bannerV3,
    NeteaseEndpoint.batch => batch,
    NeteaseEndpoint.broadcastCategoryRegionGet => broadcastCategoryRegionGet,
    NeteaseEndpoint.broadcastChannelCollectList => broadcastChannelCollectList,
    NeteaseEndpoint.broadcastChannelCurrentinfo => broadcastChannelCurrentinfo,
    NeteaseEndpoint.broadcastChannelList => broadcastChannelList,
    NeteaseEndpoint.broadcastSub => broadcastSub,
    NeteaseEndpoint.calendar => calendar,
    NeteaseEndpoint.captchaSafeSent => captchaSafeSent,
    NeteaseEndpoint.captchaSent => captchaSent,
    NeteaseEndpoint.captchaSentV1 => captchaSentV1,
    NeteaseEndpoint.captchaVerify => captchaVerify,
    NeteaseEndpoint.cellphoneExistenceCheck => cellphoneExistenceCheck,
    NeteaseEndpoint.chartDetail => chartDetail,
    NeteaseEndpoint.chartSongDetail => chartSongDetail,
    NeteaseEndpoint.checkMusic => checkMusic,
    NeteaseEndpoint.cloud => cloud,
    NeteaseEndpoint.cloudImport => cloudImport,
    NeteaseEndpoint.cloudLyricGet => cloudLyricGet,
    NeteaseEndpoint.cloudMatch => cloudMatch,
    NeteaseEndpoint.cloudUploadComplete => cloudUploadComplete,
    NeteaseEndpoint.cloudUploadToken => cloudUploadToken,
    NeteaseEndpoint.cloudsearch => cloudsearch,
    NeteaseEndpoint.comment => comment,
    NeteaseEndpoint.commentAdd => commentAdd,
    NeteaseEndpoint.commentAlbum => commentAlbum,
    NeteaseEndpoint.commentDefaultText => commentDefaultText,
    NeteaseEndpoint.commentDelete => commentDelete,
    NeteaseEndpoint.commentDj => commentDj,
    NeteaseEndpoint.commentEvent => commentEvent,
    NeteaseEndpoint.commentFloor => commentFloor,
    NeteaseEndpoint.commentHot => commentHot,
    NeteaseEndpoint.commentHotwallSquareInfo => commentHotwallSquareInfo,
    NeteaseEndpoint.commentHugList => commentHugList,
    NeteaseEndpoint.commentInfoList => commentInfoList,
    NeteaseEndpoint.commentLike => commentLike,
    NeteaseEndpoint.commentMusic => commentMusic,
    NeteaseEndpoint.commentMv => commentMv,
    NeteaseEndpoint.commentNew => commentNew,
    NeteaseEndpoint.commentPlaylist => commentPlaylist,
    NeteaseEndpoint.commentReply => commentReply,
    NeteaseEndpoint.commentReport => commentReport,
    NeteaseEndpoint.commentVideo => commentVideo,
    NeteaseEndpoint.countriesCodeList => countriesCodeList,
    NeteaseEndpoint.creatorAuthinfoGet => creatorAuthinfoGet,
    NeteaseEndpoint.dailySignin => dailySignin,
    NeteaseEndpoint.decrypt => decrypt,
    NeteaseEndpoint.deviceKickoff => deviceKickoff,
    NeteaseEndpoint.deviceList => deviceList,
    NeteaseEndpoint.deviceinfoCenterUpload => deviceinfoCenterUpload,
    NeteaseEndpoint.digitalAlbumDetail => digitalAlbumDetail,
    NeteaseEndpoint.digitalAlbumOrdering => digitalAlbumOrdering,
    NeteaseEndpoint.digitalAlbumPurchased => digitalAlbumPurchased,
    NeteaseEndpoint.digitalAlbumSales => digitalAlbumSales,
    NeteaseEndpoint.dislikeList => dislikeList,
    NeteaseEndpoint.djRadioTop => djRadioTop,
    NeteaseEndpoint.djBanner => djBanner,
    NeteaseEndpoint.djCategoryExcludehot => djCategoryExcludehot,
    NeteaseEndpoint.djCategoryList => djCategoryList,
    NeteaseEndpoint.djCategoryRecommend => djCategoryRecommend,
    NeteaseEndpoint.djCatelist => djCatelist,
    NeteaseEndpoint.djDetail => djDetail,
    NeteaseEndpoint.djDifmAllStyleChannel => djDifmAllStyleChannel,
    NeteaseEndpoint.djDifmChannelSubscribe => djDifmChannelSubscribe,
    NeteaseEndpoint.djDifmChannelUnsubscribe => djDifmChannelUnsubscribe,
    NeteaseEndpoint.djDifmPlayingTracksList => djDifmPlayingTracksList,
    NeteaseEndpoint.djDifmSubscribeChannelsGet => djDifmSubscribeChannelsGet,
    NeteaseEndpoint.djHot => djHot,
    NeteaseEndpoint.djPaygift => djPaygift,
    NeteaseEndpoint.djPersonalizeRecommend => djPersonalizeRecommend,
    NeteaseEndpoint.djProgram => djProgram,
    NeteaseEndpoint.djProgramDetail => djProgramDetail,
    NeteaseEndpoint.djProgramToplist => djProgramToplist,
    NeteaseEndpoint.djProgramToplistHours => djProgramToplistHours,
    NeteaseEndpoint.djRadioHot => djRadioHot,
    NeteaseEndpoint.djRecommend => djRecommend,
    NeteaseEndpoint.djRecommendType => djRecommendType,
    NeteaseEndpoint.djSub => djSub,
    NeteaseEndpoint.djSublist => djSublist,
    NeteaseEndpoint.djSubscriber => djSubscriber,
    NeteaseEndpoint.djTodayPerfered => djTodayPerfered,
    NeteaseEndpoint.djToplist => djToplist,
    NeteaseEndpoint.djToplistHours => djToplistHours,
    NeteaseEndpoint.djToplistNewcomer => djToplistNewcomer,
    NeteaseEndpoint.djToplistPay => djToplistPay,
    NeteaseEndpoint.djToplistPopular => djToplistPopular,
    NeteaseEndpoint.eapiDecrypt => eapiDecrypt,
    NeteaseEndpoint.event => event,
    NeteaseEndpoint.eventDel => eventDel,
    NeteaseEndpoint.eventForward => eventForward,
    NeteaseEndpoint.eventPrivacy => eventPrivacy,
    NeteaseEndpoint.eventSearch => eventSearch,
    NeteaseEndpoint.fansGroupDetail => fansGroupDetail,
    NeteaseEndpoint.fansGroupFeedRecommend => fansGroupFeedRecommend,
    NeteaseEndpoint.fansGroupUserGroupDetail => fansGroupUserGroupDetail,
    NeteaseEndpoint.fansGroupUserGroups => fansGroupUserGroups,
    NeteaseEndpoint.fanscenterBasicinfoAgeGet => fanscenterBasicinfoAgeGet,
    NeteaseEndpoint.fanscenterBasicinfoGenderGet =>
      fanscenterBasicinfoGenderGet,
    NeteaseEndpoint.fanscenterBasicinfoProvinceGet =>
      fanscenterBasicinfoProvinceGet,
    NeteaseEndpoint.fanscenterOverviewGet => fanscenterOverviewGet,
    NeteaseEndpoint.fanscenterTrendList => fanscenterTrendList,
    NeteaseEndpoint.fmTrash => fmTrash,
    NeteaseEndpoint.follow => follow,
    NeteaseEndpoint.getUserids => getUserids,
    NeteaseEndpoint.historyRecommendSongs => historyRecommendSongs,
    NeteaseEndpoint.historyRecommendSongsDetail => historyRecommendSongsDetail,
    NeteaseEndpoint.homepageBlockPage => homepageBlockPage,
    NeteaseEndpoint.homepageDragonBall => homepageDragonBall,
    NeteaseEndpoint.hotTopic => hotTopic,
    NeteaseEndpoint.hugComment => hugComment,
    NeteaseEndpoint.innerVersion => innerVersion,
    NeteaseEndpoint.lbsCityCode => lbsCityCode,
    NeteaseEndpoint.like => like,
    NeteaseEndpoint.likeV1 => likeV1,
    NeteaseEndpoint.likelist => likelist,
    NeteaseEndpoint.listenDataRealtimeReport => listenDataRealtimeReport,
    NeteaseEndpoint.listenDataReport => listenDataReport,
    NeteaseEndpoint.listenDataSongPlayRank => listenDataSongPlayRank,
    NeteaseEndpoint.listenDataTodaySong => listenDataTodaySong,
    NeteaseEndpoint.listenDataTotal => listenDataTotal,
    NeteaseEndpoint.listenDataYearReport => listenDataYearReport,
    NeteaseEndpoint.listentogetherAccept => listentogetherAccept,
    NeteaseEndpoint.listentogetherEnd => listentogetherEnd,
    NeteaseEndpoint.listentogetherHeatbeat => listentogetherHeatbeat,
    NeteaseEndpoint.listentogetherPlayCommand => listentogetherPlayCommand,
    NeteaseEndpoint.listentogetherRoomCheck => listentogetherRoomCheck,
    NeteaseEndpoint.listentogetherRoomCreate => listentogetherRoomCreate,
    NeteaseEndpoint.listentogetherStatus => listentogetherStatus,
    NeteaseEndpoint.listentogetherSyncListCommand =>
      listentogetherSyncListCommand,
    NeteaseEndpoint.listentogetherSyncPlaylistGet =>
      listentogetherSyncPlaylistGet,
    NeteaseEndpoint.login => login,
    NeteaseEndpoint.loginCellphone => loginCellphone,
    NeteaseEndpoint.loginQrCheck => loginQrCheck,
    NeteaseEndpoint.loginQrCreate => loginQrCreate,
    NeteaseEndpoint.loginQrKey => loginQrKey,
    NeteaseEndpoint.loginRefresh => loginRefresh,
    NeteaseEndpoint.loginStatus => loginStatus,
    NeteaseEndpoint.logout => logout,
    NeteaseEndpoint.lyric => lyric,
    NeteaseEndpoint.lyricNew => lyricNew,
    NeteaseEndpoint.middlePlayDoLottery => middlePlayDoLottery,
    NeteaseEndpoint.middlePlayLotteryRemainChance =>
      middlePlayLotteryRemainChance,
    NeteaseEndpoint.mlogMusicRcmd => mlogMusicRcmd,
    NeteaseEndpoint.mlogMycollect => mlogMycollect,
    NeteaseEndpoint.mlogToVideo => mlogToVideo,
    NeteaseEndpoint.mlogUrl => mlogUrl,
    NeteaseEndpoint.msgComments => msgComments,
    NeteaseEndpoint.msgForwards => msgForwards,
    NeteaseEndpoint.msgNotices => msgNotices,
    NeteaseEndpoint.msgPrivate => msgPrivate,
    NeteaseEndpoint.msgPrivateHistory => msgPrivateHistory,
    NeteaseEndpoint.msgRecentcontact => msgRecentcontact,
    NeteaseEndpoint.musicFirstListenInfo => musicFirstListenInfo,
    NeteaseEndpoint.musicianCloudbean => musicianCloudbean,
    NeteaseEndpoint.musicianCloudbeanObtain => musicianCloudbeanObtain,
    NeteaseEndpoint.musicianDataOverview => musicianDataOverview,
    NeteaseEndpoint.musicianPlayTrend => musicianPlayTrend,
    NeteaseEndpoint.musicianSign => musicianSign,
    NeteaseEndpoint.musicianTasks => musicianTasks,
    NeteaseEndpoint.musicianTasksNew => musicianTasksNew,
    NeteaseEndpoint.musicianVipTasks => musicianVipTasks,
    NeteaseEndpoint.mvAll => mvAll,
    NeteaseEndpoint.mvDetail => mvDetail,
    NeteaseEndpoint.mvDetailInfo => mvDetailInfo,
    NeteaseEndpoint.mvExclusiveRcmd => mvExclusiveRcmd,
    NeteaseEndpoint.mvFirst => mvFirst,
    NeteaseEndpoint.mvSub => mvSub,
    NeteaseEndpoint.mvSublist => mvSublist,
    NeteaseEndpoint.mvUrl => mvUrl,
    NeteaseEndpoint.nicknameCheck => nicknameCheck,
    NeteaseEndpoint.personalFm => personalFm,
    NeteaseEndpoint.personalFmMode => personalFmMode,
    NeteaseEndpoint.personalized => personalized,
    NeteaseEndpoint.personalizedDjprogram => personalizedDjprogram,
    NeteaseEndpoint.personalizedMv => personalizedMv,
    NeteaseEndpoint.personalizedNewsong => personalizedNewsong,
    NeteaseEndpoint.personalizedPrivatecontent => personalizedPrivatecontent,
    NeteaseEndpoint.personalizedPrivatecontentList =>
      personalizedPrivatecontentList,
    NeteaseEndpoint.plCount => plCount,
    NeteaseEndpoint.playlistCategoryList => playlistCategoryList,
    NeteaseEndpoint.playlistCatlist => playlistCatlist,
    NeteaseEndpoint.playlistCoverUpdate => playlistCoverUpdate,
    NeteaseEndpoint.playlistCreate => playlistCreate,
    NeteaseEndpoint.playlistDelete => playlistDelete,
    NeteaseEndpoint.playlistDescUpdate => playlistDescUpdate,
    NeteaseEndpoint.playlistDetail => playlistDetail,
    NeteaseEndpoint.playlistDetailDynamic => playlistDetailDynamic,
    NeteaseEndpoint.playlistDetailRcmdGet => playlistDetailRcmdGet,
    NeteaseEndpoint.playlistHighqualityTags => playlistHighqualityTags,
    NeteaseEndpoint.playlistHot => playlistHot,
    NeteaseEndpoint.playlistImportNameTaskCreate =>
      playlistImportNameTaskCreate,
    NeteaseEndpoint.playlistImportTaskStatus => playlistImportTaskStatus,
    NeteaseEndpoint.playlistMylike => playlistMylike,
    NeteaseEndpoint.playlistNameUpdate => playlistNameUpdate,
    NeteaseEndpoint.playlistOrderUpdate => playlistOrderUpdate,
    NeteaseEndpoint.playlistPrivacy => playlistPrivacy,
    NeteaseEndpoint.playlistSubscribe => playlistSubscribe,
    NeteaseEndpoint.playlistSubscribers => playlistSubscribers,
    NeteaseEndpoint.playlistTagsUpdate => playlistTagsUpdate,
    NeteaseEndpoint.playlistTrackAdd => playlistTrackAdd,
    NeteaseEndpoint.playlistTrackAll => playlistTrackAll,
    NeteaseEndpoint.playlistTrackDelete => playlistTrackDelete,
    NeteaseEndpoint.playlistTracks => playlistTracks,
    NeteaseEndpoint.playlistUpdate => playlistUpdate,
    NeteaseEndpoint.playlistUpdatePlaycount => playlistUpdatePlaycount,
    NeteaseEndpoint.playlistVideoRecent => playlistVideoRecent,
    NeteaseEndpoint.playmodeIntelligenceList => playmodeIntelligenceList,
    NeteaseEndpoint.playmodeSongVector => playmodeSongVector,
    NeteaseEndpoint.programRecommend => programRecommend,
    NeteaseEndpoint.radioSportGet => radioSportGet,
    NeteaseEndpoint.rebind => rebind,
    NeteaseEndpoint.recentListenList => recentListenList,
    NeteaseEndpoint.recommendCategoryConfigs => recommendCategoryConfigs,
    NeteaseEndpoint.recommendCategorySet => recommendCategorySet,
    NeteaseEndpoint.recommendCategorySongs => recommendCategorySongs,
    NeteaseEndpoint.recommendResource => recommendResource,
    NeteaseEndpoint.recommendSongs => recommendSongs,
    NeteaseEndpoint.recommendSongsDislike => recommendSongsDislike,
    NeteaseEndpoint.recommendSongsV1 => recommendSongsV1,
    NeteaseEndpoint.recordRecentAlbum => recordRecentAlbum,
    NeteaseEndpoint.recordRecentDj => recordRecentDj,
    NeteaseEndpoint.recordRecentPlaylist => recordRecentPlaylist,
    NeteaseEndpoint.recordRecentSong => recordRecentSong,
    NeteaseEndpoint.recordRecentVideo => recordRecentVideo,
    NeteaseEndpoint.recordRecentVoice => recordRecentVoice,
    NeteaseEndpoint.registerAnonimous => registerAnonimous,
    NeteaseEndpoint.registerCellphone => registerCellphone,
    NeteaseEndpoint.registerChecktokenV2 => registerChecktokenV2,
    NeteaseEndpoint.registerChecktokenV3 => registerChecktokenV3,
    NeteaseEndpoint.registerNeapikey => registerNeapikey,
    NeteaseEndpoint.registerXeapikey => registerXeapikey,
    NeteaseEndpoint.relatedAllvideo => relatedAllvideo,
    NeteaseEndpoint.relatedPlaylist => relatedPlaylist,
    NeteaseEndpoint.relayPlayStateSubmit => relayPlayStateSubmit,
    NeteaseEndpoint.repUgcActivityCollect => repUgcActivityCollect,
    NeteaseEndpoint.repUgcActivityGet => repUgcActivityGet,
    NeteaseEndpoint.repUgcExamInfoGet => repUgcExamInfoGet,
    NeteaseEndpoint.repUgcExamQuestionSingleGet => repUgcExamQuestionSingleGet,
    NeteaseEndpoint.repUgcExamResultGet => repUgcExamResultGet,
    NeteaseEndpoint.repUgcExamStart => repUgcExamStart,
    NeteaseEndpoint.repUgcExamSubmit => repUgcExamSubmit,
    NeteaseEndpoint.repUgcUserCollectVip => repUgcUserCollectVip,
    NeteaseEndpoint.repUgcUserGet => repUgcUserGet,
    NeteaseEndpoint.repUgcUserSign => repUgcUserSign,
    NeteaseEndpoint.repUgcUserVip => repUgcUserVip,
    NeteaseEndpoint.resourceLike => resourceLike,
    NeteaseEndpoint.satiResourceList => satiResourceList,
    NeteaseEndpoint.satiResourceListMore => satiResourceListMore,
    NeteaseEndpoint.satiResourceSub => satiResourceSub,
    NeteaseEndpoint.satiResourceSubList => satiResourceSubList,
    NeteaseEndpoint.satiTagList => satiTagList,
    NeteaseEndpoint.satiTimesceneResourcesGet => satiTimesceneResourcesGet,
    NeteaseEndpoint.scrobble => scrobble,
    NeteaseEndpoint.scrobbleV1 => scrobbleV1,
    NeteaseEndpoint.search => search,
    NeteaseEndpoint.searchDefault => searchDefault,
    NeteaseEndpoint.searchHot => searchHot,
    NeteaseEndpoint.searchHotDetail => searchHotDetail,
    NeteaseEndpoint.searchLyric => searchLyric,
    NeteaseEndpoint.searchMatch => searchMatch,
    NeteaseEndpoint.searchMultimatch => searchMultimatch,
    NeteaseEndpoint.searchSongListPage => searchSongListPage,
    NeteaseEndpoint.searchSuggest => searchSuggest,
    NeteaseEndpoint.searchSuggestMobile => searchSuggestMobile,
    NeteaseEndpoint.searchSuggestPc => searchSuggestPc,
    NeteaseEndpoint.sendAlbum => sendAlbum,
    NeteaseEndpoint.sendPlaylist => sendPlaylist,
    NeteaseEndpoint.sendSong => sendSong,
    NeteaseEndpoint.sendText => sendText,
    NeteaseEndpoint.setting => setting,
    NeteaseEndpoint.shareResource => shareResource,
    NeteaseEndpoint.sheetList => sheetList,
    NeteaseEndpoint.sheetPreview => sheetPreview,
    NeteaseEndpoint.signHappyInfo => signHappyInfo,
    NeteaseEndpoint.signinProgress => signinProgress,
    NeteaseEndpoint.simiArtist => simiArtist,
    NeteaseEndpoint.simiMv => simiMv,
    NeteaseEndpoint.simiPlaylist => simiPlaylist,
    NeteaseEndpoint.simiSong => simiSong,
    NeteaseEndpoint.simiUser => simiUser,
    NeteaseEndpoint.songChorus => songChorus,
    NeteaseEndpoint.songCloudDownload => songCloudDownload,
    NeteaseEndpoint.songCopyrightRcmd => songCopyrightRcmd,
    NeteaseEndpoint.songCreators => songCreators,
    NeteaseEndpoint.songDetail => songDetail,
    NeteaseEndpoint.songDownlist => songDownlist,
    NeteaseEndpoint.songDownloadUrl => songDownloadUrl,
    NeteaseEndpoint.songDownloadUrlV1 => songDownloadUrlV1,
    NeteaseEndpoint.songDynamicCover => songDynamicCover,
    NeteaseEndpoint.songLike => songLike,
    NeteaseEndpoint.songLikeCheck => songLikeCheck,
    NeteaseEndpoint.songLyricsMark => songLyricsMark,
    NeteaseEndpoint.songLyricsMarkAdd => songLyricsMarkAdd,
    NeteaseEndpoint.songLyricsMarkDel => songLyricsMarkDel,
    NeteaseEndpoint.songLyricsMarkUserPage => songLyricsMarkUserPage,
    NeteaseEndpoint.songMonthdownlist => songMonthdownlist,
    NeteaseEndpoint.songMusicDetail => songMusicDetail,
    NeteaseEndpoint.songOrderUpdate => songOrderUpdate,
    NeteaseEndpoint.songPurchased => songPurchased,
    NeteaseEndpoint.songRedCount => songRedCount,
    NeteaseEndpoint.songSimiGet => songSimiGet,
    NeteaseEndpoint.songSingledownlist => songSingledownlist,
    NeteaseEndpoint.songUrl => songUrl,
    NeteaseEndpoint.songUrlMatch => songUrlMatch,
    NeteaseEndpoint.songUrlNcmget => songUrlNcmget,
    NeteaseEndpoint.songUrlV1 => songUrlV1,
    NeteaseEndpoint.songUrlV1302 => songUrlV1302,
    NeteaseEndpoint.songWikiInfo => songWikiInfo,
    NeteaseEndpoint.songWikiSummary => songWikiSummary,
    NeteaseEndpoint.starpickCommentsSummary => starpickCommentsSummary,
    NeteaseEndpoint.styleAlbum => styleAlbum,
    NeteaseEndpoint.styleArtist => styleArtist,
    NeteaseEndpoint.styleDetail => styleDetail,
    NeteaseEndpoint.styleList => styleList,
    NeteaseEndpoint.stylePlaylist => stylePlaylist,
    NeteaseEndpoint.stylePreference => stylePreference,
    NeteaseEndpoint.styleSong => styleSong,
    NeteaseEndpoint.summaryAnnual => summaryAnnual,
    NeteaseEndpoint.thinktankAuditResourceDetail =>
      thinktankAuditResourceDetail,
    NeteaseEndpoint.thinktankAuditResourceUpdate =>
      thinktankAuditResourceUpdate,
    NeteaseEndpoint.thresholdDetailGet => thresholdDetailGet,
    NeteaseEndpoint.topAlbum => topAlbum,
    NeteaseEndpoint.topArtists => topArtists,
    NeteaseEndpoint.topList => topList,
    NeteaseEndpoint.topMv => topMv,
    NeteaseEndpoint.topPlaylist => topPlaylist,
    NeteaseEndpoint.topPlaylistHighquality => topPlaylistHighquality,
    NeteaseEndpoint.topSong => topSong,
    NeteaseEndpoint.topicDetail => topicDetail,
    NeteaseEndpoint.topicDetailEventHot => topicDetailEventHot,
    NeteaseEndpoint.topicSublist => topicSublist,
    NeteaseEndpoint.toplist => toplist,
    NeteaseEndpoint.toplistArtist => toplistArtist,
    NeteaseEndpoint.toplistDetail => toplistDetail,
    NeteaseEndpoint.toplistDetailV2 => toplistDetailV2,
    NeteaseEndpoint.ugcAlbumGet => ugcAlbumGet,
    NeteaseEndpoint.ugcArtistGet => ugcArtistGet,
    NeteaseEndpoint.ugcArtistSearch => ugcArtistSearch,
    NeteaseEndpoint.ugcDetail => ugcDetail,
    NeteaseEndpoint.ugcMvGet => ugcMvGet,
    NeteaseEndpoint.ugcSongGet => ugcSongGet,
    NeteaseEndpoint.ugcUserDevote => ugcUserDevote,
    NeteaseEndpoint.userAccount => userAccount,
    NeteaseEndpoint.userAudio => userAudio,
    NeteaseEndpoint.userBinding => userBinding,
    NeteaseEndpoint.userBindingcellphone => userBindingcellphone,
    NeteaseEndpoint.userCloud => userCloud,
    NeteaseEndpoint.userCloudDel => userCloudDel,
    NeteaseEndpoint.userCloudDetail => userCloudDetail,
    NeteaseEndpoint.userCommentHistory => userCommentHistory,
    NeteaseEndpoint.userDetail => userDetail,
    NeteaseEndpoint.userDetailNew => userDetailNew,
    NeteaseEndpoint.userDj => userDj,
    NeteaseEndpoint.userEvent => userEvent,
    NeteaseEndpoint.userEventAll => userEventAll,
    NeteaseEndpoint.userFollowMixed => userFollowMixed,
    NeteaseEndpoint.userFolloweds => userFolloweds,
    NeteaseEndpoint.userFollows => userFollows,
    NeteaseEndpoint.userLevel => userLevel,
    NeteaseEndpoint.userMedal => userMedal,
    NeteaseEndpoint.userMutualfollowGet => userMutualfollowGet,
    NeteaseEndpoint.userPlaylist => userPlaylist,
    NeteaseEndpoint.userPlaylistCollect => userPlaylistCollect,
    NeteaseEndpoint.userPlaylistCreate => userPlaylistCreate,
    NeteaseEndpoint.userRecord => userRecord,
    NeteaseEndpoint.userReplacephone => userReplacephone,
    NeteaseEndpoint.userSocialStatus => userSocialStatus,
    NeteaseEndpoint.userSocialStatusEdit => userSocialStatusEdit,
    NeteaseEndpoint.userSocialStatusRcmd => userSocialStatusRcmd,
    NeteaseEndpoint.userSocialStatusSupport => userSocialStatusSupport,
    NeteaseEndpoint.userSubcount => userSubcount,
    NeteaseEndpoint.userUpdate => userUpdate,
    NeteaseEndpoint.verifyGetQr => verifyGetQr,
    NeteaseEndpoint.verifyQrcodestatus => verifyQrcodestatus,
    NeteaseEndpoint.videoCategoryList => videoCategoryList,
    NeteaseEndpoint.videoDetail => videoDetail,
    NeteaseEndpoint.videoDetailInfo => videoDetailInfo,
    NeteaseEndpoint.videoGroup => videoGroup,
    NeteaseEndpoint.videoGroupList => videoGroupList,
    NeteaseEndpoint.videoSub => videoSub,
    NeteaseEndpoint.videoTimelineAll => videoTimelineAll,
    NeteaseEndpoint.videoTimelineRecommend => videoTimelineRecommend,
    NeteaseEndpoint.videoUrl => videoUrl,
    NeteaseEndpoint.vipGrowthpoint => vipGrowthpoint,
    NeteaseEndpoint.vipGrowthpointDetails => vipGrowthpointDetails,
    NeteaseEndpoint.vipGrowthpointGet => vipGrowthpointGet,
    NeteaseEndpoint.vipGrowthpointGetall => vipGrowthpointGetall,
    NeteaseEndpoint.vipInfo => vipInfo,
    NeteaseEndpoint.vipInfoV2 => vipInfoV2,
    NeteaseEndpoint.vipSign => vipSign,
    NeteaseEndpoint.vipSignDetail => vipSignDetail,
    NeteaseEndpoint.vipSignHistory => vipSignHistory,
    NeteaseEndpoint.vipSignInfo => vipSignInfo,
    NeteaseEndpoint.vipTasks => vipTasks,
    NeteaseEndpoint.vipTasksV1 => vipTasksV1,
    NeteaseEndpoint.vipTimemachine => vipTimemachine,
    NeteaseEndpoint.voiceDelete => voiceDelete,
    NeteaseEndpoint.voiceDetail => voiceDetail,
    NeteaseEndpoint.voiceLyric => voiceLyric,
    NeteaseEndpoint.voiceUpload => voiceUpload,
    NeteaseEndpoint.voicelistDetail => voicelistDetail,
    NeteaseEndpoint.voicelistList => voicelistList,
    NeteaseEndpoint.voicelistListSearch => voicelistListSearch,
    NeteaseEndpoint.voicelistMyCreated => voicelistMyCreated,
    NeteaseEndpoint.voicelistSearch => voicelistSearch,
    NeteaseEndpoint.voicelistTrans => voicelistTrans,
    NeteaseEndpoint.weblog => weblog,
    NeteaseEndpoint.yunbei => yunbei,
    NeteaseEndpoint.yunbeiExpense => yunbeiExpense,
    NeteaseEndpoint.yunbeiInfo => yunbeiInfo,
    NeteaseEndpoint.yunbeiRcmdSong => yunbeiRcmdSong,
    NeteaseEndpoint.yunbeiRcmdSongHistory => yunbeiRcmdSongHistory,
    NeteaseEndpoint.yunbeiReceipt => yunbeiReceipt,
    NeteaseEndpoint.yunbeiSign => yunbeiSign,
    NeteaseEndpoint.yunbeiTaskFinish => yunbeiTaskFinish,
    NeteaseEndpoint.yunbeiTaskFinishV1 => yunbeiTaskFinishV1,
    NeteaseEndpoint.yunbeiTaskListV1 => yunbeiTaskListV1,
    NeteaseEndpoint.yunbeiTaskRecommendSong => yunbeiTaskRecommendSong,
    NeteaseEndpoint.yunbeiTasks => yunbeiTasks,
    NeteaseEndpoint.yunbeiTasksTodo => yunbeiTasksTodo,
    NeteaseEndpoint.yunbeiToday => yunbeiToday,
  };
}
