import logging
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.status import HTTP_200_OK, HTTP_400_BAD_REQUEST

from RtcTokenBuilder import RtcTokenBuilder, Role_Publisher
from django.conf import settings

logger = logging.getLogger(__name__)

class AgoraTokenView(APIView):
    authentication_classes = []
    permission_classes = []

    def post(self, request, format=None):
        channel_name = (request.data.get("channelName") or "").strip()
        # user_id = request.user.id
        user_id = 1
        if not channel_name:
            return Response(
                data={"channelName": ["This field is required."]},
                status=HTTP_400_BAD_REQUEST,
            )

        token = RtcTokenBuilder.buildTokenWithUid(
            appId=settings.AGORA_APP_ID,
            appCertificate=settings.AGORA_PRIMARY_CERT,
            channelName=channel_name,
            uid=user_id,
            role=Role_Publisher,
            privilegeExpiredTs=settings.AGORA_EXPIRED
        )
        logger.info(f"Channel Name: {channel_name}")
        logger.info(f"uid: {user_id}")
        logger.info(f"agora token: {token}")
        return Response(data={
            "agora_token": token,
            "uid": user_id
        }, status=HTTP_200_OK)
